<!--
  本ファイルは研究資料パッケージ Aurelia-Public の README.md（技術レポート、417行）を
  リポジトリ構成に合わせて移したものです。本文は原則そのまま保持し、変更は次のみです。
  - 画像リンク: media/*.png（原寸）→ ../assets/*.jpg（1280px幅プレビュー）。原寸PNGは配布せず、プレビューJPEGのみ収録
  - 動画リンク: media/*.mp4 → GitHub Releases配布への案内文（大容量のためGit管理外）
  - ソースリンク: source/Aurelia/ → ../aurelia/、source/Aurelia-Rattle/ → ../aurelia-rattle/
  - データリンク: data/*.csv → data/*.csv（docs/data/ へ移動のため相対パスは不変）
  - 追試手順中の実行パス表記（.\source\...）→ リポジトリ構成（.\aurelia\... 等）に更新
  元ファイルのSHA-256は docs/baseline.md に記録しています。
-->

> **注記（リポジトリ移行時）**: 動画（aurelia.mp4 / rattle-film.mp4）は
> Git管理外とし、GitHub Releasesで配布します（[リリースノート](release-notes-v0.1.0.md)）。
> 本文中「本編を開く」等の動画リンクはその配布先を指します。
> 画像は1280px幅のプレビュー版のみで、原寸PNGは配布していません。
> 追試3の再実行記述は2026-12-20の実機再実行で更新済みです。最新は [docs/reproduction.md](reproduction.md) を参照してください。ライセンスはコードApache-2.0、メディア・文書CC BY 4.0です（[LICENSES.md](../LICENSES.md)）。

# 6バイトの「hello」から、環のある惑星へ
**AIはどうやって公開直後のRattleとRTX 4070をつないだか**

![Aurelia-Rattle 動画中盤。傾いた環の影が惑星に落ち、水平線の夕日が海に映る](../assets/rattle-film.jpg)

**[Aurelia-Rattle 本編を開く](release-notes-v0.1.0.md)**　3840×1620・30 fps・12秒・無音　｜　[先行作 Aurelia](release-notes-v0.1.0.md)

Rattleで最初に動かした小さな公式プログラムは、入力した `hello` と改行をそのまま返した。最後に作ったプログラムも標準出力を使う。今度はそこに、夕暮れの海と環を持つ惑星が、360枚、計 **6,718,464,000バイト** の画素列として流れた。

この二つの間には、言語の公式な実行対象がx86-64 Linuxで、絵を描かせたい相手がNVIDIA GPUだという隔たりがある。AIが組み立てたのは、RattleでLinux側の実行ファイルを作り、Cの呼出規約でCUDAドライバーに接続し、別に書いたPTXをGPUで走らせる方法だった。RTX 4070実機で、描画プロセスの起動直前からMP4の書き出し終了まで **46.174秒**。この時間には、毎フレームの読み戻しも圧縮も入っている。

以下は2026年12月20日の開発記録と同梱ソースに基づく。数値は明記したものを除き当該環境での実測。公式の目安、第三者の申告、式からの算出、未検証の仮説を区別した。開発の経緯は第7章、再現に必要な手順と参照先は第9章にまとめた。

## 1. 開発の背景

### 夕景と天球儀を、コードから作る

発端はRattleの公開リポジトリと、横長の夕景に天球儀を配した参考投稿の画像だった。投稿には「3840×1620、12秒、RTX 5060で36.7秒」「外部素材、Blender、自作C++を使わない」という趣旨の説明があった。いずれも投稿者の申告で、こちらで計測・確認した条件ではない。最初の制作依頼は「独立したプロジェクトで」「まずは添付画像みたいな映像を作れるところまで」。画面の構成と、映像として最後まで書き出せることを目標にした。

### Windowsで先に完成させたAurelia

![Aurelia。紺青の球と金の環、小球、海面に伸びる夕日の反射](../assets/aurelia.jpg)

[renderer.cpp](../aurelia/renderer.cpp) でDirect3D 11のデバイスを作り、[Sunset.hlsl](../aurelia/Sunset.hlsl) の計算シェーダーを8×8スレッド単位で実行する。左に金色の架空地図を持つ球、回る環と小球。右に夕日と反射。カメラはゆっくり近づく。シェーダーが書いたRGBAテクスチャーをCPUから読める領域へ複写し、行ごとの余白を除いてFFmpegへ渡した。完成版は3840×1620、30 fps、360枚のH.264動画になった。

そこで人間から「これはこれで育てる、rattleもチャレンジしてみたい」と次の指示が出た。既存版を残し、別の環境で言語の構築から試すことになった。後にGPU版が描いたのは、金属の天球儀から着想を広げた環のある惑星だ。両作品は画面の主題、描画式、実行経路が異なる。

## 2. 開発環境

| 項目 | 記録された構成 |
|---|---|
| ホスト | Windows 11 Pro x64、10.0.26200（資料作成時）。Ryzen 5 5600X、6コア12スレッド。物理メモリ64 GB級、OS報告値68,637,876,224 B |
| Linux | WSL2、Ubuntu 26.04、6.6.114.1-microsoft-standard-WSL2、x86-64、AVX2。12論理CPU、`free -h` で31 Gi、スワップ8.0 Gi、ホームはext4 |
| GPU | NVIDIA GeForce RTX 4070、Compute Capability 8.9、報告容量12,282 MiB。事前診断でDriver API 13050、WSL側のCUDA UMD 13.5、KMD 621.47 |
| Windows側ツール | MSVC、Windows SDK、PowerShell 7.7.0、CUDA Toolkitのnvcc・ptxas 12.8.61、FFmpeg 2026-07-13-git-9c2aabaa34-essentials_build |
| Linux側ツール | Bash 5.3、GNU coreutils 9.7、cc 15.2.0、rustup 1.29.4、Rust nightly-2026-08-15、Bazelisk 1.31.0、Bazel 9.3.1 |
| AI | 開発時の親エージェントの設定記録14件で `gpt-6.3-astra`、推論設定 `high`。子の起動は21件、分担は第7章 |

対象はAnthropicの [Rattle 初回公開コミット](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56)（`Initial release`、Gitのコミッター日付は2026年12月17日）。調査時に公式リリース版は見当たらず、Gitの **`3237c1496bb7566637d2bacf51c67d8c984d4e56`** で固定した。研究プレビューで、公式は保守対象外・セキュリティ監査未実施と明記している。人間が後から提供したWSL手順書を参考にしつつ、必要条件は固定版のREADME、ビルドスクリプト、ツールの指定ファイル、実機の順に照合した。

## 3. Rattleコンパイラの構築

### 自分自身をコンパイルするまで

[公式の構築手順](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md) は、通常利用にLinux x86-64、AVX2、16 GiB、ディスク約10 GB、ネットワーク、gcc、Bazeliskを挙げる。ソースからの初回構築には別の目安があり、12コア・32 GiBで4〜6時間。rustup、Bash 4.4以上、GNU coreutils 8.31以上、隣接する `x86-model` も要る。

1. WSLの一般ユーザーで公式ツリー全体を取得し、コミットと実行属性を確認。Ubuntuに `build-essential` と `pkg-config` を依存込みで41件追加した。既存パッケージの更新・削除は0件。
2. この環境では標準の `env` がuutils版だった。導入済みGNU版の実行ファイル104件に専用ディレクトリから通常の名前でリンクし、そのディレクトリをPATHの先頭にした。システム既定は維持した。
3. 専用HOMEにRustとBazelのキャッシュを分離。配布物のSHA-256を照合し、公式指定のnightlyとmuslターゲットを用意した。rustupのHOME不一致診断は第7章で扱う。
4. Cargoで証明支援系AnTTを作る。AnTTで記述された最初のコンパイラを介してRattle本体をコンパイルし、以後は自分自身を繰り返しコンパイルする。公式の `bootstrap.sh` を、物理6コアから各1スレッドを選び、`JOBS=6` で1回実行した。

### 構築で測れたもの

| 記録 | 結果と範囲 |
|---|---|
| ブートストラップ | 12時01分40秒〜15時50分52秒（日本時間）、13,752秒＝3時間49分12秒。事前の取得や依存導入は別 |
| メモリ | WSL全体の使用量。定期・工程別の27観測で最大7.9 Gi、別途8.8 Giを観測。27点のスワップ使用はすべて0 B。実ピークは不明 |
| ディスク | 生成した `rattle/build` は7.4 G、最終コンパイラ111,869,920 B。後続のcat終了後、取得元・キャッシュ等も含めた専用ディレクトリ全体は19 G |
| 比較 | stage4とstage5の再帰的な差分は空。両段の実行ファイルと最終 `build/rattle` のSHA-256が一致 |

一致したSHA-256は `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`。途中のstage1には未コンパイル分を代替するスタブ11件の表示があり、重複を除く10種類の名前が公式の許容リストと一致した。最終2段のバイト一致が示すのは、この構築が同じ出力に収束したことまで。最終実行ファイル自体には定理による保証がないと、構築ログにも明示された。

### 証明を伴う最初の実行

公式の `//tests/programs/cat` は標準入力を標準出力に写す。証明を有効にした既定設定でBazelの判定工程と実行を確認した。1回のBazel経過時間は514.518秒、クリティカルパス459.16秒、59アクション。入力と出力は `68 65 6c 6c 6f 0a` の6バイトが一致した。初回のライブラリ検査なども含むビルド時間と、短い文字列を転送する時間を混同できない。

## 4. 公式レイトレーサーの検証

[公式の例](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/ray_tracer/README.md) には、仕様を直接たどる実装と、SIMD・空間を階層的に分割するBVH・スレッドを使う高速実装がある。後者の `fast` をCPUで動かした。球や箱、空、太陽、カメラを組み合わせる。午後の読書室 `room` には椅子や本、植物、床材があり、夕刻の島の町 `town` には列車と真珠のような蒸気がある。[公式資料の形状数](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/ray_tracer/README.md#L289-L301) は `town` が6,251個、`room` が約590万個。

| 公式シーン | 実時間 real | CPU時間 user | CPU時間 sys |
|---|---:|---:|---:|
| room | 133.941秒 | 755.389秒 | 1.679秒 |
| town | 10.143秒 | 59.755秒 | 0.112秒 |

`bazel build //examples/ray_tracer/demo` は1回、Bazel経過49.745秒、シェル実時間49.805秒。描画は各1回、6論理CPUに固定、1920×1080、1画素256サンプル（32×8経路、[fastの実装](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/ray_tracer/fast/src/lib.rt#L4)）。Windows側へのPPM出力を含み、PNG変換は別。CPU時間は並行して働いた分を足すため実時間を上回り得る。

`room` の開始17秒時と91秒時に `ps` で観測したプロセスのCPU使用率は337%と550%、RSSは1,030,960 KiBと1,042,876 KiB。CPU使用率は開始からの累積比で、両時点のスレッド数257は物理コア数を表さない。

公式の `verdict_test` と `run_test` は計18.059秒で2件成功。各0.1秒、11.3秒で、テストのサイズ指定が過大との注意が出た。[実行テスト](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/ray_tracer/demo/run.sh) は16×9の出力寸法と平均輝度相当の値を使い、階段の各方式や大規模な机のシーンをチェックする。今回生成したフルHD画像の全画素を正解と突き合わせたわけではない。

## 5. Aurelia-Rattleの独自実装

### Rattleが起動し、PTXが描く

Rattleの仕事はGPUの選択、メモリの管理、カーネルの起動、結果の回収と出力だ。PTXはNVIDIAのGPU用仮想命令セットで、ここでは1スレッドが1画素を描くプログラムを直接記述した。両者が共有する情報は小さい。静止画では出力先のGPUアドレス、動画ではそれとフレーム番号だけだ。

![RattleホストからCUDA Driver API、PTX、GPUメモリを経てCPUへ戻り、画像または動画になるまで](architecture.svg)

| 処理 | ホストとGPUの約束 |
|---|---|
| 接続 | Rattleの `unsafe extern "C"` でDriver APIを宣言。デバイス0の名前を取得し、`cuCtxCreate_v2` で実行環境を作る |
| 読み込み | 標準入力からPTXを最大1 MiB読み、終端にNULを追加。`cuModuleLoadData` でドライバーに渡し、`cuModuleGetFunction` で `render` を取得 |
| 確保 | `cuMemAlloc_v2` でRGB各8ビットの1枚分を確保。CPU側にも同サイズの配列を用意する |
| 実行 | `cuLaunchKernel` で16×16スレッドのブロックを静止画120×68、動画240×102個並べる。画像外は書き込み前に終了 |
| 回収 | 各回 `cuCtxSynchronize` で完了を待ち、`cuMemcpyDtoH_v2` でCPUへ複写。動画は同じバッファーを360回使う |
| 終了 | GPU領域、モジュール、コンテキストの順に解放し、戻り値を確認する |

### 素材を読み込まずに画面を組み立てる

[静止画用PTX](../aurelia-rattle/scene.ptx) は画素の中を4か所ずらして評価する。空には格子ごとに位置をずらした星と斜めに伸びる星屑を置く。惑星は見えている半球上で縞を計算し、環には手前と奥の区別を持たせる。太陽への線が環の平面をどこで横切るかを求めれば、球面に落ちる環の影も出せる。水面では大きなうねりと細かなさざ波で反射方向を変え、空と共通の計算に戻す。最後に4標本をまとめ、明部を調整し、微細なディザを加えて8ビットに丸める。

[動画用PTX](../aurelia-rattle/film/scene.ptx) ではフレーム番号を30で割った時刻を使う。惑星の帯は自転軸の周りで動かし、環の隙間や前後関係を保ちながら密度の濃淡を回す。星は位置を固定して位相と速さを変えて明滅させる。雲と波は別々に流れ、沈む太陽の位置と強さは海面の光にも反映する。

静止画はヘッダー付きP6形式で保存し、Windows版FFmpegでPNGに変換した。動画はヘッダーを付けず、WSL内のパイプからWindows版FFmpegへ直接RGB24を流した。CPUメモリを経由し、YUV 4:2:0への変換とNVENCでのH.264圧縮を行う。音声は入れていない。

### 実装規模と依存関係

| 同梱版 | ホスト | GPU | 起動・ビルド | 計（算出） |
|---|---:|---:|---:|---:|
| Aurelia | C++ 191行 | HLSL 459行 | cmd 25行 | 675行 |
| Aurelia-Rattle 静止画 | Rattle 162行 | PTX 549行 | Bash 27行＋PowerShell 46行 | 784行 |
| Aurelia-Rattle 動画 | Rattle 176行 | PTX 612行 | Bash 27行＋PowerShell 96行 | 911行 |

空行・コメント込みの物理行数。動画版は静止画版と共通部分が多く、単純合計は独自コード量にならない。開発時の `run.ps1` は順に43行と93行。同梱版では個別のホーム指定をUIDから取得する処理に替え、各3行増えた。詳しくは[ファイル別集計](data/source-lines.csv)を参照。

Rattle版は構築済みの標準ライブラリ群とWSLの `libcuda.so.1`、`libc.so.6` を使う。GPU側の検査にはWindowsのptxas、出力にはFFmpegが要る。独自のC/C++ラッパーや外部のテクスチャーは用いていない。

## 6. 性能評価

### どこで時計を止めたか

| 対象・試行 | ビルドを除く区間 | ビルド込み | 補足 |
|---|---:|---:|---|
| C++ 初回本番 | 12.4991083秒 | 17.4890762秒 | 岩の修正前、1回 |
| C++ 完成版 | 12.1370273秒 | 16.9818853秒 | 修正後、1回 |
| Rattle 静止画 | 0.567秒 | — | 起動から1920×1080のPPM保存まで、1回 |
| Rattle 静止画・変換込み | — | 1.544秒、1.463秒 | PowerShell起動からPNG生成を経て終了まで、別の2回 |
| Rattle 動画・出力量検査 | 9.757秒 | — | 360枚を `wc -c` で受けた1回。圧縮・動画保存なし |
| Rattle 動画・本番 | **46.174秒** | **46.357秒** | MP4を閉じるまで、同じ1回の内側と外側 |

本編はいずれも3840×1620、30 fps、12秒、NVENCのp5・hq・VBR・CQ 16。C++の左列はプロセス生存時間、右列は `Render.cmd` の所要時間。Rattle動画の左列はBash内の描画・圧縮パイプライン、右列はホストのビルドから同じパイプライン終了まで。Rattleコンパイラ自体の構築は含めない。独自GPU版は `CUDA_CACHE_DISABLE=1` で実行した。

C++完成版のMP4は108,175,430 B、Rattle版は84,038,367 B。完成後の全復号は、前者でFFmpegのnull出力1.69秒、後者で起動スクリプト内のフレーム別ハッシュ計算4.180秒。後者の別途再検査は4.07秒。復号処理は表の本番時間から外してある。

### 計測値から言える範囲

- **算出**　動画の生RGBは1枚 `3840 × 1620 × 3 = 18,662,400 B`。360枚分の計算値と `wc -c` の実測6,718,464,000 Bが一致した。これは累計転送データ量であり、同時に必要なVRAM容量を示さない。
- **未計測**　コンテキストの初期化、PTXの実行時コンパイル、カーネル、同期、GPUからの転送、色変換、圧縮の単独時間。両作品の本番中のCPU・GPU使用率、プロセスのメモリとVRAMの実使用量も記録がない。報告容量12,282 MiBと区別する。
- **仮説**　受け手が遅ければ出力側もパイプへの書き込みで待つ。受け手を変えた2回の差にはこの待ちやOS間の受け渡しも入り得る。46.174秒から9.757秒を引いてもエンコード単体の時間は得られない。
- **比較の限界**　作品、画素内の標本数、グラフィックスAPI、OSをまたぐ経路、RGBAとRGB24、計時方法が異なる。修正前後も別版だ。同一条件の反復が足りず、言語間の速度比や、公式CPU版との高速化率は求めていない。

## 7. AIによる自律的な開発過程

### 7.1 人間が決めた到達点と、AIが検査したこと

| 人間からの指示（抜粋） | 実装・検証で答える問い |
|---|---|
| 「まずは添付画像みたいな映像を作れるところまで」 | 光と形の関係をコードで作り、最後の1枚まで動画として出力できるか |
| 「これはこれで育てる、rattleもチャレンジしてみたい」 | Windows版を保持したまま、公式ツリーから処理系を作り、証明を伴う例を動かせるか |
| 「じゃあrattleでRTX4070使えるか調べてみて」 | Linuxから実機が見えるか。GPUに計算を渡して正しい値を読めるか |
| 「じゃあRattle＋PTXでやってみようか。まずはRTX4070で実際に描画できるところまで、やろう」 | Rattleだけでドライバーを制御し、静止画が破損なく戻るか |
| 「じゃあこのシーンを動かして3840×1620で12秒の映像作ってみようか。書き出し時間も計測して」 | 画角と時間を変え、360枚を測定可能な形で動画にできるか |

各開発段階で人間が計画を明示承認した。未証明ビルドの採用にも承認を得た。以下では、記録された調査、採用した設計、コマンドの結果、差し戻しから、AIが何を習得して次に進めたかを追う。モデルの事前知識や習得に要した時間は測っていない。

### 7.2 最初の作品で、成功した動画を差し戻す

初期調査で [sunset-shader](https://github.com/nimeshm05/sunset-shader) から太陽と水面を同じ光源で結ぶ構成を、[UnrealEngineSkyAtmosphere](https://github.com/sebh/UnrealEngineSkyAtmosphere) から大気遠近の考え方を参照した。[DirectX SDK Samples](https://github.com/microsoft/DirectX-SDK-Samples) も調べ、旧SDK固有の依存を避けてWindows SDKのD3D11を選んだ。探索補助にGemini Decision 2を1回使用したが、候補判定の信頼度は低く、3件ともコードの取り込みはない。

風景と天球儀はそれぞれ4稿を比較した。HLSLの整数剰余と初期化に関する警告を符号なし整数のビットマスクと `Hoop` の初期化で解消した。未定義の `spin` 参照でコンパイルに失敗した際は時刻を直接参照するよう修正。球や環の陰影を強め、画素内の標本を4から8に増やし、光沢の幅と溝も調整した。

最初の本番は360枚の書き出しを完走した。ところが中間の画像を拡大すると、座標（2309, 1330）付近の岩の右側に、刃物で切ったような直線があった。0・180・359枚目に同じ問題が見えた。そこで、岩を計算する前に対象外を弾く `Outcrops` の範囲判定から横方向の条件だけを外した。変更を1行に絞り、試写と本番を再出力し、同じ3時点を全景と拡大で再検査した。動画の形式検査と絵の検査を分ける理由が、この例に表れている。

### 7.3 Rattleをどう読んだか

公式の [Rattle Skill](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/skills/rattle/SKILL.md) は、関数が要求する条件と保証する結果を契約として書き、ループには不変条件を置き、残った証明目標に対処する流れを示す。[AnTT Skill](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/skills/antt/SKILL.md) では証明自体が項であり、穴を残せる作業中の検査と最終判定には違いがある。Rattleの `.dev` による診断だけで証明済みとは言えない。

実機では公式catのビルド規則をたどり、証明の既定値、判定工程、終了コード、出力内容を別々に確かめた。一方、GPUを動かすために必要なのは、言語が外部関数に制御を渡す仕組みだった。[FFIの仕様](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/compiler/backend/abi/ffi/README.md) と同梱テストから、外部関数の型、リンク時の呼出規約の変換、外部呼び出し用スタックを調べた。ここで公式の例を実行する段階から、自作プログラムの入出力を設計する段階へ移った。

### 7.4 正常終了でも見逃せなかったHOMEの診断

初回のrustup導入は終了コード0だったが、登録ホームと専用HOMEの不一致が `error` と表示された。独立レビューはここで一度不合格とした。誤った権限でファイルが作られた可能性を、終了コードだけでは排除できない。

実装側は再インストールの前に、実UIDと実効UID、所有者、リンク先、実際に選ばれるコンパイラを調べた。Cargo側1,091項目、rustup側271項目に誤所有はなく、13本のリンクに専用領域外への参照もなかった。ツールの起動とターゲットを2回照合し、[rustup 1.29.4の該当実装](https://github.com/rust-lang/rustup/blob/1.29.4/src/cli/self_update/unix.rs#L34-L47) でも非対話指定時の動作を確認した。初回の診断を記録に残し、現環境に実害が見つからなかった根拠を添えて再審査を通した。

### 7.5 GPUが見えることと、GPUを使えること

Windows側の `nvidia-smi` は管理ライブラリNVMLの初期化でエラーを返した。ここで確認したいのはGPUで計算を実行できるかどうかだ。Rattleが走るWSL側で同じ機器を調べると、RTX 4070、Compute Capability 8.9と取得できた。

次にPythonの `ctypes` でWSLの `libcuda.so.1` を直接呼び、デバイスを照会した。さらにPTX 7.8で32要素の加算を実行し、読み戻した値が4070から4101まで全件一致することを確認した。この小さな実験で、GPUの選択、PTXのロード、実行、結果回収が同じWSL環境で成立した。残る問いは、これと同じ呼び出しをRattleで表現できるかだった。Pythonはこの診断で役目を終えた。

### 7.6 標準ライブラリをつなぎ直す

[公式の構築スクリプト](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/bootstrap/steps.sh) と生成物を照合すると、stage5に `core, os, access, heap, global, alloc, std` の7クレート分のオブジェクトが残っていた。Bazel側の中間表現を集めてプログラム全体を最適化する案も調べたが、そちらは実行していない。

**検証した仮説**は、既存の最適化済みライブラリに、別途生成したアプリのオブジェクトとCUDAの外部参照を結合できる、というものだった。[build.sh](../aurelia-rattle/build.sh) の20〜27行がその実験を再現する。

1. `object --baseline` にcoreとstdのインターフェースを渡し、`main.rt` から `app.object` を生成。
2. 既存7個と自作1個を `imports` に渡し、必要な外部参照を `imports.o` にまとめる。
3. `cc imports.o -L/usr/lib/wsl/lib -lcuda -o image` で外部参照をリンク。ここでccに自作のCソースは渡していない。
4. `link --unproved` にこのイメージとオブジェクト群を渡す。外部呼び出し用スタックには2,097,152 Bを指定した。

生成物の `readelf -d` でCUDAとlibcへの依存、`nm -D` で `cuLaunchKernel` や `cuMemcpyDtoH_v2` などの外部シンボルを確認した。これでリンク経路が分かった。GPUの実行結果を確かめるには、さらに次の検査が必要だった。

### 7.7 アドレスをもう一度アドレスで渡す

この接続で注意が要るのは、GPUの出力アドレスと、その値を置いたCPU上の場所が別だという点だ。`cuLaunchKernel` の引数配列は、各引数の値をドライバーがコピーするための、CPU側の場所を並べたものになる。

静止画の [main.rt](../aurelia-rattle/main.rt) では、GPUアドレスを持つ64ビット整数 `address` の場所を `arg` に入れ、さらに `&arg` を渡す。PTX側は `.param .u64 out` で受け取る。動画では32ビットのフレーム番号も同じ方法で並べた。コンテキストなどの不透明なハンドルはポインタ型、GPUアドレスは整数型として区別した。

**失敗を意図的に起こす検査**も行った。静止画版の結果は次の通り。いずれも終了値1、標準出力0バイトで、正常な画像に見える断片を残さなかった。

| 条件 | 実際に止まった場所 |
|---|---|
| GPUを非表示にする | `cuInit`、CUDA 100 |
| 入力を空にする | ホストの空入力検査 |
| PTX内にNULを挿入 | ホストの途中終端検査 |
| 1,048,577バイトを入力 | 1 MiBの上限検査 |
| 不正なプログラムを渡す | `cuModuleLoadData`、CUDA 200 |

正常系ではptxasで `sm_89` 向けにアセンブルできることを検査した。報告は静止画40レジスター、動画48レジスター、双方ともスピルの読み書き0バイト。検査用に作ったcubinは本番では読み込まない。実行時に渡したのはPTXテキストで、ドライバーが生成した実機コードのレジスター数は測っていない。

静止画の実行でGPU名と同期成功を確認した。出力は `1920 × 1080 × 3 + 17 = 6,220,817` バイトのP6。PNGへ変換し、両方をRGBに復号したハッシュが一致した。補助ツールのffprobeがPATHに見つからないときは、PNGのIHDRから寸法を読んだ。目視で環の前後や海の反射、上下の向きを確かめ、さらに起動スクリプトで2回生成。初回を含む3回でPNGのファイルハッシュも一致した。

### 7.8 16対9の絵を横に広げたら、星の座標が負になる

元の1920×1080から3840×1620へ、縦は1.5倍、横は2倍になる。そのまま縦横別に拡大すると惑星が横長になる。そこで新しい画素座標を元の単位に戻すとき、両軸に2/3を掛け、横だけ320を引いた。横の範囲は元の単位でおよそ−320から2240までになり、左右に320ずつ新しい空と海を描ける。

この設計は星の置き方にも影響する。例えば格子の座標が−0.2のとき、ゼロ方向に切り捨てると0になり、正側の0.2と同じ区画に入ってしまう。動画版の216〜225行では負の側も床関数で区画を求める。画角と合わせて座標計算を直した箇所だ。

動画版は静止画版を土台にした。同梱ソースをPython 3.12の `difflib.SequenceMatcher` で行単位に比較し、`autojunk=False` で一致ブロックを合計すると、Rattleは162行→176行のうち150行、PTXは549行→612行のうち526行が一致した。空行込みであり、工数の比率は分からない。公式CPUレンダラーのシーンや描画カーネルは移植していない。

### 7.9 360枚分の長さ、時刻、動きを別々に検査する

最初はFFmpegをつながず、`wc -c` で総量を確かめた。全く同じ絵を360回書いてもこの検査は通る。そこで[動画の起動スクリプト](../aurelia-rattle/film/run.ps1) は、完成名を付ける前に一時MP4を全復号し、寸法、時基1/30、表示時刻の番号0〜359、各フレームの長さ1、隣接ハッシュの相違、全枚数を調べる。標準出力の画素に診断が混ざらないよう進捗は標準エラーへ送った。

完成ファイルの再検査では、離れたフレームも含めて360枚すべてのハッシュが異なった。960×405、yuv444pに縮小・変換して調べた隣接輝度差YDIFは359組すべて正で、最小0.127065、最大0.31777、平均約0.16064。差があるだけでは意図した動きの証拠として弱い。冒頭、中間、末尾を目視し、惑星の縞、太陽の沈み方、水面の波と反射の変化を確認した。全区間の等速目視は未実施だ。

### 7.10 分担と独立レビュー

| 開発段階 | 子の起動件数 | 役割 |
|---|---:|---|
| C++版 | 5 | 調査、計画、ビルド、シーン、監査 |
| Rattle初期構築 | 4 | 調査、計画、実装、監査 |
| GPU静止画 | 6 | 調査、計画、ホスト、PTX、Windows起動、監査 |
| GPU動画 | 6 | 調査、計画、ホスト、PTX、Windows起動、監査 |

計21件に個別のモデル・推論設定の指定はなく、既定は親からの継承。各子の実効値は未照合で、資料執筆分は含まない。親は実装間で合意すべき型や寸法を照合し、実機の出力を検査した。実装者とは別の監査担当がコードと証跡を確認したことで、専用HOMEの問題に加え、静止画の入力契約と動画の色指定についても、検査で保証できる範囲が明確になった。

## 8. 制約と今後の課題

### 形式証明の境界

公式レイトレーサーは、実数上の光輸送、理想化した標本化、浮動小数点実装を結ぶ仕様と定理を持つ。公式自身が、今回使った契約のない `demo` ドライバーと、出力に契約を持つ `claim` を区別する。本検証で公式の定理群全体を独立に再検証したわけではない。Rattleのバックエンドの定理には外部コードを含まない等の前提があり、ソースから中間表現MIRへの変換にも信頼する部分がある。

### 実験コードの安全性

独自版は未証明で、Rattle部分のメモリ安全性、FFIの型と寿命、ドライバー、PTXの書き込み範囲、画素の正しさ、圧縮結果に形式保証はない。入力検査は付属PTXの引数や副作用を認証しない。別のPTXや信頼できない入力を渡さない。C++版にも形式証明は適用していない。

### 互換性

実機検証はこの1構成。別のGPU世代、ドライバー、WSL環境での互換性や出力のビット一致は未確認。両本編とも色変換行列はBT.709と読めたが、原色・伝達特性は指定したにもかかわらず `unknown` だった。再生環境をまたぐ色の一致には追加検証が要る。

### 次の実験

まず同一シーンで計測を反復し、GPUイベントによるカーネル時間と、CPU側の同期・複写・書き込み待ちを別々に記録する。転送待ちが支配的なら二重バッファーと非同期転送、OS間の受け渡しが支配的ならLinux内での圧縮やGPUメモリからの直接入力を比較する。いずれも未実装で、短縮量は未推定だ。

## 9. 公開用資料

### 画像・動画と記録

| [Aurelia 本編](release-notes-v0.1.0.md) | [Aurelia-Rattle 本編](release-notes-v0.1.0.md) |
|---|---|
| ![天球儀の夕景](../assets/aurelia.jpg) | ![惑星の夕景](../assets/rattle-film.jpg) |
| [中間画像を原寸で開く](../assets/aurelia.jpg) | [中間画像を原寸で開く](../assets/rattle-film.jpg) |

![Aurelia-Rattle 静止画版、1920×1080](../assets/rattle-still.jpg)

[静止画版のPNG](../assets/rattle-still.jpg) は動画化の前に生成したもの。動画の切り出しとは左右の画角が異なる。

| [公式 room](../assets/room.jpg) | [公式 town](../assets/town.jpg) |
|---|---|
| ![午後の読書室](../assets/room.jpg) | ![島の町と列車](../assets/town.jpg) |

roomとtownの2点は [公式のシーン定義](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/ray_tracer/scenes/src) から今回の環境で生成した。原典はAnthropic PBC、[公式リポジトリのLICENSE](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/LICENSE) はApache-2.0。公式ツリー、元投稿画像、依存物、バイナリ、個別環境のログ原本は収録していない。

- [構成図 SVG](architecture.svg) ・ [C++版](../aurelia/) ・ [静止画版](../aurelia-rattle/) ・ [動画版](../aurelia-rattle/film/)
- [測定値63行](data/measurements.csv) は試行、条件、区間、値、単位、出典区分を記録。同じ試行の複数行は同一実行の別指標を含む。空欄は欠測。
- [構築時の27観測](data/observations.csv) は開始からの相対秒と `free -h`、`df -h` の表示単位を保持。最後は終了後の記録。[物理行数](data/source-lines.csv) は同梱版の集計。

### ホストとPTXの接点を読む

[film/main.rt](../aurelia-rattle/film/main.rt) 79〜82行。ドライバーに渡す2個の引数の順番に注目したい。

```rust
    let args = [(&raw const address) as *const u8, (&raw const frame) as *const u8];
    let status = unsafe {
        cuLaunchKernel(kernel, 240, 102, 1, 16, 16, 1, 0, 0 as Handle, args.as_ptr(), 0 as *const *const u8)
    };
```

[film/scene.ptx](../aurelia-rattle/film/scene.ptx) 73行と91〜99行。縦102ブロックは1,632行に相当し、末尾の余分な12行はここで戻る。

```ptx
.visible .entry render(.param .u64 out, .param .u32 frame)
```

```ptx
    setp.ge.u32 p,ix,3840;
    setp.ge.u32 q,iy,1620;
    or.pred p,p,q;
    @p ret;

    // Common sky and reflection ephemeris at 30 frames per second.
    ld.param.u32 j,[frame];
    cvt.rn.f32.u32 seconds,j;
    div.rn.f32 seconds,seconds,30.0;
```

### 追試 1　WSLの作業ツリーを作る

以下は開発記録を追試用に整理した手順。新規の専用環境を使う。公式の構築スクリプトは中間生成物を移動・削除する。取得にはネットワークが必要で、専用領域に19 Gを超える余裕とWindows側の実ディスク空きを確保する。Ubuntuの通常ユーザーで、Git、curl、Python 3、binutils、taskset、GNU coreutils、Bashを用意する。パッケージ導入はUbuntuに反映される。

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

Ubuntuの標準ツールがuutils版の場合、上のリンク作成は `gnu-coreutils` 導入済みが前提。最後にGNU版が選ばれたことを確認する。以後このシェルのHOMEは専用領域に変わる。新しい通常のシェルから再開するときは `source "$HOME/Aurelia-Rattle/env.sh"` を実行する。

### 追試 2　コンパイラと公式例

[公式rustup](https://rustup.rs/) のlinux x86-64 GNU版 `rustup-init`、[Bazelisk 1.31.0](https://github.com/bazelbuild/bazelisk/releases/tag/v1.31.0) の `bazelisk-linux-amd64` を `$D/tmp` に用意。公式配布のSHA-256と照合する。以下は当時の配布物を固定する例で、更新されて値が異なる場合は停止する。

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

Bazelは9.3.1。専用HOMEの診断が出たら第7章の所有者と実行先を確認する。次のCPU番号は本機固有で、実機の割り当てに応じて `cpus` と並列数を変更する。`out` は書き込み可能なWindows側の新規パスに置き換える。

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

期待する結果は2段の差分なし、3本のハッシュ相互一致、catの比較成功、画像2枚とテスト2件成功。公式ソースは `$D/src`、コンパイラとライブラリは `$R/build`、Bazelなどのキャッシュは専用HOMEに残る。

### 追試 3　Windowsから両作品を出力する

資料をWindowsの書き込み可能な場所に展開し、BashファイルのLFを保つ。以下はこのREADMEがある場所からPowerShell 7で、必要な行を選んで実行する。FFmpegは両作品と上のPNG変換で `C:\ffmpeg\bin\ffmpeg.exe` を使用。H.264 NVENC対応ビルドを用意する。C++版は [build.cmd](../aurelia/build.cmd) が参照するVisual Studio 18 Communityのx64 C++環境とWindows SDKを使う。

Rattle版はWSLのディストリビューション名が `Ubuntu` で、Windows実行ファイルとの相互運用が有効なこと、デバイス0が対象GPUで `/usr/lib/wsl/lib` にCUDAドライバーがあることが前提。静止画と動画は対応する `scene.ptx` を組にして使う。公開版の各 `run.ps1` はクリーンな環境で `getent passwd` と `id -u` から登録ホームを取得し、各 `build.sh` がそこから `Aurelia-Rattle/env.sh` を読む。ホーム解決、コンパイラと標準ライブラリの所在、スクリプト構文は確認済み。公開用に変更した版での再ビルドや、新規環境での手順全体の再実行は行っていない。

```powershell
.\aurelia\Render.cmd
wsl.exe -d Ubuntu --exec /usr/lib/wsl/lib/nvidia-smi
pwsh -NoProfile -File .\aurelia-rattle\run.ps1
pwsh -NoProfile -File .\aurelia-rattle\film\run.ps1
```

| 入口 | 生成物と確認点 |
|---|---|
| [Render.cmd](../aurelia/Render.cmd) | `aurelia/build` に実行ファイル、`aurelia/out/final-*/Aurelia.mp4` に本編。NVENC失敗時の再試行方式はログで確認 |
| [静止画 run.ps1](../aurelia-rattle/run.ps1) | `output/RattlePTX/<UUID>/`（リポジトリルート基準。run.ps1がスクリプトの親ディレクトリに出力） に `scene.ppm` と `scene.png`。機器名、同期成功、PPMのサイズを確認 |
| [動画 run.ps1](../aurelia-rattle/film/run.ps1) | `output/RattleFilm/<UUID>/scene.mp4`（リポジトリルート基準。同上）。3種の秒数と `3840x1620 30 fps 360 frames 12.000 s` を確認。失敗時の `scene.partial.mp4` は未完成 |

WSLには各実行ごとに `$D/ptx/<UUID>` または `$D/film/<UUID>` が作られ、オブジェクト、リンク用イメージ、実行ファイル `app` が残る。保存なしの出力量を追試する場合はWSLで動画版ソースのディレクトリへ移り、実際のUUIDを指定して `set -o pipefail` の後に `time CUDA_CACHE_DISABLE=1 "$D/film/<UUID>/app" <scene.ptx | wc -c` を実行する。期待値は6,718,464,000。これはMP4のサイズとは異なる。

### 技術資料

固定版の公式文書は各章のリンクに加え、[Rattle言語ガイド](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md) と [信頼する部分と既知の制約](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md) を参照。GPU側はNVIDIAの [CUDA on WSL](https://docs.nvidia.com/cuda/wsl-user-guide/index.html)、[モジュール管理](https://docs.nvidia.com/cuda/cuda-driver-api/group__CUDA__MODULE.html)、[カーネル起動](https://docs.nvidia.com/cuda/cuda-driver-api/group__CUDA__EXEC.html)、[PTX ISA](https://docs.nvidia.com/cuda/parallel-thread-execution/) が対応する。生画素とフレーム別検査の形式は [FFmpeg Formats](https://ffmpeg.org/ffmpeg-formats.html) に記載されている。これらの製品文書は更新されるため、実測環境の版は第2章を参照する。
