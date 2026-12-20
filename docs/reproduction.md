# 再現・追試手順

技術レポート [technical-report.md](technical-report.md) 第9章の追試手順を、リポジトリ構成に合わせて整理したものです。数値・条件の出典は技術レポートと [data/measurements.csv](data/measurements.csv) です。

## 先に読む注意点

- **公開版 `run.ps1` は2026-12-20に実機でエンドツーエンド再実行済みです（静止画1920×1080、動画3840×1620・30fps・360フレーム・12.000秒。PowerShell 7必須（`#requires 7.0`、5.1では実行不可））**。公開用に変更した各 `run.ps1`（開発版から各+3行、ホーム解決をUID取得方式に変更）で再ビルド・再描画まで通しています。新規環境での手順全体の再実行は未実施です。
- **環境依存の絶対パスが固定**されています（下表）。環境変数等による上書き手段はありません。ソースは原則そのまま公開しており、勝手な書き換えはしていません。将来の改善案として、環境変数（例: `AURELIA_FFMPEG`、`AURELIA_VSVCVARS`）での上書きを別途提案しますが、現行版には未適用です。
- **PTXは `.target sm_89` 固定**（RTX 4070 / Compute Capability 8.9 向け）です。sm_89未満のGPUではそのまま読み込めない可能性が高く、別GPU世代での互換性は未確認です。
- **信頼できないPTXを渡さないでください。** ホストは標準入力のPTXをそのままGPUで実行します。入力検査は上限（1 MiB）・空・NULのみで、内容の認証はしません。
- `#[unconfined]` 属性（独自ホストの全関数に付与）の正確な意味は、公式文書が同梱されていないため本資料では未確認です。独自版は `link --unproved` で未証明であり、メモリ安全性・FFI・PTX書き込み範囲・画素の正しさに形式保証はありません。
- 実行のたびにWSL側 `$D/ptx/<UUID>` / `$D/film/<UUID>` と出力側UUIDディレクトリが残ります。掃除手順は用意されていないため、繰り返し追試すると蓄積します。失敗時の `scene.partial.mp4` も残ります。

### 環境依存パスの所在

| 場所 | 内容 |
|---|---|
| `aurelia/renderer.cpp:102`、`aurelia-rattle/run.ps1:38`、`aurelia-rattle/film/run.ps1:13` | `C:\ffmpeg\bin\ffmpeg.exe`（スラッシュ表記含む） |
| `aurelia/build.cmd:4` | `C:\Program Files\Microsoft Visual Studio\18\Community\...`（VS 18 Community固定） |
| `aurelia-rattle/film/run.ps1:36` | `/mnt/c/ffmpeg/bin/ffmpeg.exe` |
| `aurelia-rattle/run.ps1`、`aurelia-rattle/film/run.ps1` | WSLディストリビューション名 `Ubuntu` 固定、デバイス0固定 |
| `aurelia-rattle/build.sh:24`、`aurelia-rattle/film/build.sh:24` | `/usr/lib/wsl/lib`（WSL側CUDAドライバー配置）前提 |

## 追試1　WSLの作業ツリーを作る

開発記録を追試用に整理した手順です。新規の専用環境を使ってください。公式の構築スクリプトは中間生成物を移動・削除します。取得にはネットワークが必要で、専用領域に19 GBを超える余裕とWindows側の実ディスク空きを確保してください。Ubuntuの通常ユーザーで、Git、curl、Python 3、binutils、taskset、GNU coreutils、Bashを用意します。パッケージ導入はUbuntuに反映されます。

> 注: 下の `apt-get install` 行は元の記録通り `build-essential pkg-config` のみです。新規Ubuntuでは git / curl / gnu-coreutils が無いことがあるため、必要に応じて `git curl gnu-coreutils` 等を追加してください（元の手順への補足であり、実測記録の変更ではありません）。uutils環境で `gnu-coreutils` が未導入だとリンク作成ループは何も作らず、最後の `env --version` 確認で気づくまで進んでしまいます。

```bash
set -euo pipefail
sudo apt-get update
sudo apt-get install --no-remove --no-install-recommends build-essential pkg-config
D="$HOME/Aurelia-Rattle"
mkdir "$D"
mkdir "$D/bin" "$D/home" "$D/tmp" "$D/log"
git clone --no-checkout https://github.com/anthropics/rattle.git "$D/src"
git -C "$D/src" checkout --detach 3237c1496bb7566637d2bacf51c67d8c984d4e56
git -C "$D/src" rev-parse HEAD
if ! env --version | grep -q 'GNU coreutils'; then
  while IFS= read -r tool; do
    if [[ "$tool" == /usr/bin/gnu* && -f "$tool" && -x "$tool" ]]; then
      ln -s "$tool" "$D/bin/${tool#/usr/bin/gnu}"
    fi
  done < <(dpkg -L gnu-coreutils)
fi
cat > "$D/env.sh" <<'ENV'
export D="$(getent passwd "$(id -u)" | cut -d: -f6)/Aurelia-Rattle"
export S="$D/src"
export R="$S/rattle"
export HOME="$D/home"
export CARGO_HOME="$HOME/.cargo"
export RUSTUP_HOME="$HOME/.rustup"
export BAZELISK_HOME="$HOME/.cache/bazelisk"
export XDG_CACHE_HOME="$HOME/.cache"
export TMPDIR="$D/tmp"
export PATH="$D/bin:$CARGO_HOME/bin:/usr/bin:/bin"
export BAZELISK_VERIFY_SHA256=7f775b54bbec487efaf0f49ccda1d2ed02cd34f582edfdd6aeeec76e39ef585c
ENV
source "$D/env.sh"
env --version
```

Ubuntuの標準ツールがuutils版の場合、上のリンク作成は `gnu-coreutils` 導入済みが前提です。最後にGNU版が選ばれたことを確認してください。以後このシェルのHOMEは専用領域に変わります。新しい通常のシェルから再開するときは `source "$HOME/Aurelia-Rattle/env.sh"` を実行します。

## 追試2　コンパイラと公式例

[公式rustup](https://rustup.rs/) のlinux x86-64 GNU版 `rustup-init`、[Bazelisk 1.31.0](https://github.com/bazelbuild/bazelisk/releases/tag/v1.31.0) の `bazelisk-linux-amd64` を `$D/tmp` に用意し、公式配布のSHA-256と照合します。以下は当時の配布物を固定する例で、更新されて値が異なる場合は停止してください。

```bash
cd "$D/tmp"
sha256sum -c - <<'HASH'
dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13  rustup-init
37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1  bazelisk-linux-amd64
HASH
chmod +x rustup-init
./rustup-init -y --no-modify-path --default-toolchain none
rustup toolchain install nightly-2026-08-15 --profile minimal
(cd "$S/antt" && rustup target add x86_64-unknown-linux-musl)
install -m 0755 bazelisk-linux-amd64 "$D/bin/bazel"
cd "$R"
bazel --version
lscpu -e=CPU,CORE,SOCKET
```

Bazelは9.3.1。専用HOMEの診断が出たら技術レポート第7章の所有者と実行先を確認してください。次のCPU番号は本機固有で、実機の割り当てに応じて `cpus` と並列数を変更します。`out` は書き込み可能なWindows側の新規パスに置き換えてください。

```bash
cpus=0,2,4,6,8,10
out=/mnt/c/Rattle-demo-output
mkdir "$out"
cd "$R"
time JOBS=6 taskset -c "$cpus" ./bootstrap.sh >"$D/log/bootstrap.log" 2>&1
diff -qr build/stage4 build/stage5
sha256sum build/{stage4/rattle,stage5/rattle,rattle}
printf 'hello\n' > "$D/log/cat.in"
taskset -c "$cpus" bazel run --jobs=6 //tests/programs/cat < "$D/log/cat.in" > "$D/log/cat.out"
cmp "$D/log/cat.in" "$D/log/cat.out"
taskset -c "$cpus" bazel build //examples/ray_tracer/demo
for scene in room town; do
  time taskset -c "$cpus" bazel-bin/examples/ray_tracer/demo/demo fast "$scene" 1920 1080 > "$out/$scene.ppm"
  /mnt/c/ffmpeg/bin/ffmpeg.exe -v error -n -i pipe:0 -frames:v 1 -pix_fmt rgb24 -f image2pipe -c:v png pipe:1 < "$out/$scene.ppm" > "$out/$scene.png"
done
taskset -c "$cpus" bazel test //examples/ray_tracer/demo:verdict_test //examples/ray_tracer/demo:run_test
```

期待する結果は2段の差分なし、3本のハッシュ相互一致、catの比較成功、画像2枚とテスト2件成功。公式ソースは `$D/src`、コンパイラとライブラリは `$R/build`、Bazelなどのキャッシュは専用HOMEに残ります。bootstrapの実測は13,752秒（3時間49分12秒、取得・依存導入を除く）でした。

## 追試3　Windowsから両作品を出力する

リポジトリをWindowsの書き込み可能な場所に置き、BashファイルのLFを保ってください（`.gitattributes` でLFを強制しています）。以下はリポジトリルートからPowerShell 7で、必要な行を選んで実行します。FFmpegは両作品と上のPNG変換で `C:\ffmpeg\bin\ffmpeg.exe` を使用します。H.264 NVENC対応ビルドを用意してください。C++版は `aurelia/build.cmd` が参照するVisual Studio 18 Communityのx64 C++環境とWindows SDKを使います。

Rattle版はWSLのディストリビューション名が `Ubuntu` で、Windows実行ファイルとの相互運用が有効なこと、デバイス0が対象GPUで `/usr/lib/wsl/lib` にCUDAドライバーがあることが前提です。静止画と動画は対応する `scene.ptx` を組にして使ってください。公開版の各 `run.ps1` はクリーンな環境で `getent passwd` と `id -u` から登録ホームを取得し、各 `build.sh` がそこから `Aurelia-Rattle/env.sh` を読みます。ホーム解決、コンパイラと標準ライブラリの所在、スクリプト構文は確認済み。公開用に変更した版での再ビルド・再描画は2026-12-20に実機で完了しています（静止画1920×1080、動画3840×1620・30fps・360フレーム・12.000秒）。新規環境での手順全体の再実行は行っていません。PowerShell 7必須（`#requires 7.0`）で、Windows PowerShell 5.1では実行できません。なお `build.sh` を直接、専用HOME（`$D/home`）をHOMEにしたシェルから実行すると `$HOME/Aurelia-Rattle/env.sh` が存在せず失敗します。入口は `run.ps1` 経由です。

```powershell
.\aurelia\Render.cmd
wsl.exe -d Ubuntu --exec /usr/lib/wsl/lib/nvidia-smi
pwsh -NoProfile -File .\aurelia-rattle\run.ps1
pwsh -NoProfile -File .\aurelia-rattle\film\run.ps1
```

| 入口 | 生成物と確認点 |
|---|---|
| `aurelia/Render.cmd` | `aurelia/build/` に実行ファイル、`aurelia/out/final-*/Aurelia.mp4` に本編。NVENC失敗時の再試行方式はログで確認 |
| `aurelia-rattle/run.ps1` | `output/RattlePTX/<UUID>/`（リポジトリルート基準）に `scene.ppm` と `scene.png`。機器名、同期成功、PPMのサイズ（6,220,817 B）を確認 |
| `aurelia-rattle/film/run.ps1` | `output/RattleFilm/<UUID>/scene.mp4`（リポジトリルート基準）。3種の秒数と `3840x1620 30 fps 360 frames 12.000 s` を確認。失敗時の `scene.partial.mp4` は未完成 |

WSLには各実行ごとに `$D/ptx/<UUID>` または `$D/film/<UUID>` が作られ、オブジェクト、リンク用イメージ、実行ファイル `app` が残ります。保存なしの出力量を追試する場合はWSLで動画版ソースのディレクトリへ移り、実際のUUIDを指定して `set -o pipefail` の後に `time CUDA_CACHE_DISABLE=1 "$D/film/<UUID>/app" <scene.ptx | wc -c` を実行してください。期待値は6,718,464,000。これはMP4のサイズとは異なります。

動画版 `run.ps1` の完成前検査は寸法・時基・PTS・duration・隣接ハッシュ相違・枚数を検証しますが、コーデック、音声ストリームの有無、色メタデータは検証しません。静止画版はPPMサイズ厳密一致とPNG非空のみで、PNG寸法は検査していません。
