# Aurelia-Rattle

RattleからCUDA Driver APIを直接呼び出し、PTXでGPUレンダリングする実験。C++/HLSL版Aureliaと同居。

夕暮れの海と、環のある惑星を、コードだけで描く映像作品と、その研究開発環境。

![Aurelia-Rattle 動画中盤。傾いた環の影が惑星に落ち、水平線の夕日が海に映る](assets/rattle-film.jpg)

**動画本編（3840×1620・30 fps・12秒・無音）は GitHub Releases で配布します**（大容量のためGit管理外）。配布物一覧は [docs/release-notes-v0.1.0.md](docs/release-notes-v0.1.0.md) を参照してください。

> **ライセンス**: 独自コードは [Apache License 2.0](LICENSE)、独自メディア・文書・測定データは [CC BY 4.0](LICENSE-MEDIA.md) です。対象範囲は [LICENSES.md](LICENSES.md)、第三者由来の部分（Rattle公式シーン由来の画像等）の扱いは [docs/licenses-third-party.md](docs/licenses-third-party.md) を参照してください。

> **AI開発の開示**: 本プロジェクトのコード・文書・メディアは、AIエージェント（親エージェント `gpt-6.3-astra`、推論設定 `high`、子エージェント21件）が人間の指示・承認のもとで開発・検証したものです。経緯と分担は技術レポート第7章に記録しています。

## 2つの作品

### Aurelia（`aurelia/`）— C++ / Direct3D 11 汎用映像エンジン（継続開発）

Windows上で先に完成させた作品。`renderer.cpp` がDirect3D 11デバイスを作り、`Sunset.hlsl` の計算シェーダー（8×8スレッド）が紺青の球・金の環・小球・夕日と海面反射を描く。RGBAテクスチャーをCPUへ読み戻し、FFmpeg（NVENC）で3840×1620・30 fps・360枚のH.264動画に書き出す。外部素材・Blender不使用。

![Aurelia。紺青の球と金の環、小球、海面に伸びる夕日の反射](assets/aurelia.jpg)

### Aurelia-Rattle（`aurelia-rattle/`）— 研究開発環境

Anthropicの研究プレビュー言語 [Rattle](https://github.com/anthropics/rattle)（初回公開コミット `3237c1496bb7566637d2bacf51c67d8c984d4e56` で固定、Apache-2.0）をWSL2上でソースから構築（bootstrap 3時間49分12秒）し、Rattle製ホストが `unsafe extern "C"` 経由でCUDA Driver APIを呼び、手書きPTXカーネルをRTX 4070で実行して夕景を描く実験。静止画版（1920×1080）と動画版（`film/`、3840×1620・360枚）がある。独自ホストとPTXは**未証明**（`link --unproved`）であり、形式保証はありません。信頼できないPTX入力を渡さないでください（標準入力のPTXをそのままGPUで実行する構造です）。

![Aurelia-Rattle 静止画版 1920×1080](assets/rattle-still.jpg)

構成図: [docs/architecture.svg](docs/architecture.svg)

## クイックスタート

前提の詳細・注意点は [docs/reproduction.md](docs/reproduction.md) を必ず読んでください。特に、スクリプト内には環境依存の絶対パス（`C:\ffmpeg\bin\ffmpeg.exe`、Visual Studio 18 Community、WSLディストリビューション名 `Ubuntu` 等）が固定されており、環境が違うとそのままでは動きません。公開版 `run.ps1` は2026-12-20に元の実機でエンドツーエンド再実行済みです（静止画1920×1080、動画3840×1620・30fps・360フレーム・12.000秒。PowerShell 7必須）。新規環境での手順全体の再実行は未実施です。

### Aurelia（Windows）

```powershell
.\aurelia\Render.cmd
```

`aurelia/build/` に実行ファイル、`aurelia/out/final-*/Aurelia.mp4` に本編が出力されます。要: Visual Studio 18 Community（x64 C++環境）、Windows SDK、`C:\ffmpeg\bin\ffmpeg.exe`（NVENC対応ビルド）。

### Aurelia-Rattle（Windows + WSL2）

Rattleコンパイラの構築（数時間・19 GB超の専用領域）を含む追試手順は [docs/reproduction.md](docs/reproduction.md) にあります。構築済み環境では:

```powershell
pwsh -NoProfile -File .\aurelia-rattle\run.ps1        # 静止画 → output/RattlePTX/<UUID>/
pwsh -NoProfile -File .\aurelia-rattle\film\run.ps1   # 動画   → output/RattleFilm/<UUID>/scene.mp4
```

## ドキュメント

| 文書 | 内容 |
|---|---|
| [docs/technical-report.md](docs/technical-report.md) | 技術レポート本編（開発記録・実装・性能評価・AI開発過程・制約） |
| [docs/reproduction.md](docs/reproduction.md) | 再現・追試手順と前提・注意点 |
| [docs/benchmarks.md](docs/benchmarks.md) | 測定値の要約と読み方（単回測定・比較不能条件の明示） |
| [docs/data/](docs/data/) | 測定値CSV（measurements / observations / source-lines） |
| [docs/baseline.md](docs/baseline.md) | 最適化前ベースライン記録（行数・測定値・SHA-256・固定コミット） |
| [docs/licenses-third-party.md](docs/licenses-third-party.md) | 第三者ライセンス確認 |
| [LICENSES.md](LICENSES.md) | ライセンス（コードApache-2.0、メディア・文書CC BY 4.0） |
| [CHANGELOG.md](CHANGELOG.md) | 変更履歴 |

English overview: [README.en.md](README.en.md)

## リポジトリ構成

```
aurelia/          C++/Direct3D版（renderer.cpp, Sunset.hlsl, build.cmd, Render.cmd）
aurelia-rattle/   Rattle+PTX版 静止画（main.rt, scene.ptx, build.sh, run.ps1）
  film/           同 動画版
docs/             技術レポート・再現手順・ベンチマーク・データ・構成図
assets/           プレビュー画像（1280px幅JPEG。動画はReleases配布）
```

将来の拡張（シーン追加、エンジン分離等）を妨げないよう、作品ごとにトップレベルディレクトリを分け、文書とデータを `docs/` に集約しています。大容量ファイル（動画等）はGit管理外とし、GitHub Releasesで配布します（`.gitignore` 参照）。
