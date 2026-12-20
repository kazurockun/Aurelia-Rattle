# Aurelia-Rattle

Anthropicの研究プレビュー言語 [Rattle](https://github.com/anthropics/rattle)（初回公開コミット `3237c1496bb7566637d2bacf51c67d8c984d4e56` 固定、Apache-2.0）でRTX 4070を駆動する研究開発環境。Rattle製ホストが `unsafe extern "C"` 経由でCUDA Driver APIを呼び、手書きPTXカーネルで夕景を描きます。

![Aurelia-Rattle 静止画版](../assets/rattle-still.jpg)

| 構成 | ホスト | GPU | 入口 | 出力 |
|---|---|---|---|---|
| 静止画版（1920×1080） | `main.rt`（162行） | `scene.ptx`（549行） | `run.ps1` | `../output/RattlePTX/<UUID>/scene.png` |
| 動画版（3840×1620・360枚） | `film/main.rt`（176行） | `film/scene.ptx`（612行） | `film/run.ps1` | `../output/RattleFilm/<UUID>/scene.mp4` |

各版の `build.sh` が、構築済みRattle標準ライブラリ群と自作オブジェクトを結合して実行ファイル `app` を作ります（独自のC/C++ラッパーなし）。

## 注意

- 独自ホストとPTXは**未証明**（`link --unproved`）で、形式保証はありません。**信頼できないPTX入力を渡さないでください**（標準入力のPTXをそのままGPUで実行します）。
- PTXは `.target sm_89`（RTX 4070）固定。別GPU世代での互換性は未確認です。
- 公開版 `run.ps1` は2026-12-20に実機でエンドツーエンド再実行済みです（静止画1920×1080、動画3840×1620・30fps・360フレーム・12.000秒。PowerShell 7必須（`#requires 7.0`、5.1では実行不可））。
- 前提: WSL2（ディストリビューション名 `Ubuntu` 固定、Windows相互運用有効）、`/usr/lib/wsl/lib` のCUDAドライバー、デバイス0、`C:\ffmpeg\bin\ffmpeg.exe`、PowerShell 7。Rattleコンパイラの構築を含む手順は [../docs/reproduction.md](../docs/reproduction.md) を参照してください。
- 構成図: [../docs/architecture.svg](../docs/architecture.svg)。動画本編と原寸PNGはGitHub Releasesで配布します。
