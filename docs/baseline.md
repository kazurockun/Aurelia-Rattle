# 最適化前ベースライン記録

今後の最適化・機能追加と比較するための、現行版（研究資料パッケージ Aurelia-Public 由来）の固定記録です。数値の出典は技術レポートと `data/` のCSV、メディアのSHA-256は実ファイルから算出しました。

## 固定条件

| 項目 | 値 |
|---|---|
| Rattle固定コミット | `3237c1496bb7566637d2bacf51c67d8c984d4e56`（anthropics/rattle 初回公開コミット、`Initial release`、コミッター日付2026-12-17） |
| 研究資料ZIP SHA-256 | `6000e3d5214ff8dac35147f90ec90ec91cbfea13da9d44ab82b660a04cc8fe69` |
| 開発環境 | Windows 11 Pro x64 / Ryzen 5 5600X / RTX 4070（CC 8.9）/ WSL2 Ubuntu 26.04。詳細は技術レポート第2章 |
| 動画仕様 | 3840×1620・30 fps・360枚・12.000秒・H.264 High・yuv420p・無音・NVENC p5/hq/VBR/CQ 16 |

## ソース行数（物理行数、空行・コメント込み）

出典: [data/source-lines.csv](data/source-lines.csv)。リポジトリ配置に合わせてパスを読み替えています。

| ファイル | 行数 |
|---|---:|
| `aurelia/build.cmd` | 14 |
| `aurelia/Render.cmd` | 11 |
| `aurelia/renderer.cpp` | 191 |
| `aurelia/Sunset.hlsl` | 459 |
| `aurelia-rattle/run.ps1` | 46 |
| `aurelia-rattle/build.sh` | 27 |
| `aurelia-rattle/main.rt` | 162 |
| `aurelia-rattle/scene.ptx` | 549 |
| `aurelia-rattle/film/run.ps1` | 96 |
| `aurelia-rattle/film/build.sh` | 27 |
| `aurelia-rattle/film/main.rt` | 176 |
| `aurelia-rattle/film/scene.ptx` | 612 |

合計: Aurelia 675行 / Aurelia-Rattle静止画 784行 / 同動画 911行（静止画と動画は共通部分が多く、単純合計は独自コード量になりません。difflib一致行数: Rattle 150行、PTX 526行）。

## 主要測定値（単回測定）

詳細と注意点は [benchmarks.md](benchmarks.md) と [data/measurements.csv](data/measurements.csv)（63データ行）を参照。

| 指標 | 値 |
|---|---|
| Aurelia完成版 プロセス生存時間 / ビルド込み | 12.1370273秒 / 16.9818853秒 |
| Aurelia-Rattle静止画 PPM生成 | 0.567秒 |
| Aurelia-Rattle動画 出力量検査（`wc -c`） | 9.757秒、生RGB 6,718,464,000 B |
| Aurelia-Rattle動画 本番（パイプライン / ビルド込み） | 46.174秒 / 46.357秒 |
| Rattle bootstrap | 13,752秒（3時間49分12秒） |
| 公式ray_tracer room / town（real） | 133.941秒 / 10.143秒 |
| YDIF（隣接359組）最小 / 最大 / 平均 | 0.127065 / 0.31777 / 約0.16064 |
| ptxas報告レジスター（静止画 / 動画、スピル0） | 40 / 48（記録のみ、再検証なし） |

## メディアSHA-256

動画はGit管理外（GitHub Releases配布）。原寸PNGは配布していません。プレビューJPEGは `assets/` にあります。

| ファイル | サイズ | SHA-256 |
|---|---:|---|
| `aurelia.mp4` | 108,175,430 B | `85705cd7c9b54eb9eccc23a42ee033fca2480bc070315e68428a202735bb6685` |
| `rattle-film.mp4` | 84,038,367 B | `159d947e1f7dffc6ec6534d56d925b625107505505f098b7744da6e18fd59811` |
| `aurelia.png`（3840×1620） | 4,531,705 B | `711c3f80457c7053a923651c6c78a1d63a54b40214d214e3f2b42711de469b60` |
| `rattle-film.png`（3840×1620） | 5,539,486 B | `27703e55a043b4b5930a782db7069227e3977ff1ca0d12d602b54c69be45a6e6` |
| `rattle-still.png`（1920×1080） | 2,795,293 B | `0dbcd83f829a2c6fa678d8b7cddb6f044a9029e9316b425feb5cbf65104a67ee` |
| `room.png`（1920×1080） | 4,170,147 B | `aeba0f4c13f4a367b17fb58e00dacda551b9793cce54d62d9eedf78bd3dc989f` |
| `town.png`（1920×1080） | 2,501,929 B | `568a555e3aaa9bc22021f24597a5aa4fb3cf91303db9ed753868004b781cddf6` |
| `docs/architecture.svg` | 3,939 B | `cd334c17b21dc89318d367304d8783c4cb162e7f1cb1d3cc55b272d3b344ab01` |

中間画像 `aurelia.png` / `rattle-film.png` は各MP4の第180フレーム（0始まり）と画素完全一致を検証済みです。両MP4とも全360フレームのハッシュが相異します。

## ソースSHA-256（無改変コピーの証跡）

リポジトリ内のソースは研究資料パッケージから無改変でコピーしています。

| ファイル | SHA-256 |
|---|---|
| `aurelia/Render.cmd` | `34496d4004fe69b48311c53d205e08fb5955b0d4979f691adeb3caf49d5fa4ac` |
| `aurelia/Sunset.hlsl` | `7f6134b5b29d092e798d1bef0f3517232a98190a333da704625f8b59a472026e` |
| `aurelia/build.cmd` | `07e971d7d6ed67056d86502938f94a518d2137994e24c2be0e85aaca83b95d97` |
| `aurelia/renderer.cpp` | `9ca6023c06628d36c79aa96f64f67ca4285d1a576558b5f23ed9d07c78b42f7a` |
| `aurelia-rattle/build.sh` | `6c1405b436ab8acac752f104b8426eddae7a8b7be568b492a64c81107c9f5af8` |
| `aurelia-rattle/main.rt` | `415820403bfa85e7e7b832f501a02819832c5241cbcf6b0fee303511799fb9cf` |
| `aurelia-rattle/run.ps1` | `c3800c835251d968f9e08d9b5ba8a07591dd21cb501e4ca2cf45917b5fbee544` |
| `aurelia-rattle/scene.ptx` | `0594d6bb7af3ce4ec8c10f2d634e51efdc333e59c4f4730452f1ff3f7c007ed1` |
| `aurelia-rattle/film/build.sh` | `82452cc57a987ce3d6c61488d6c89b12d127bda5e2be7242d8c7a8e01e5b67e5` |
| `aurelia-rattle/film/main.rt` | `ecc9e5518865575f078cd7c89f564db7a78c0598433e51de7e032680ed52a130` |
| `aurelia-rattle/film/run.ps1` | `ef86b05e68247fc549037942e938fd2e750de748b5d04f48eefa573c4f8267f0` |
| `aurelia-rattle/film/scene.ptx` | `021349ee1ba2c7a40551d5e8fda2b9a8c4a8a4af25a588d2371c5b299e2e73f7` |
| 元README（技術レポート原本） | `b636fb3fc5d6adbc1776f2b791be1c1327efb17feeb2772ad6cf58d18fa6bd5e` |

## 既知の未検証事項

- 公開版 `run.ps1` は2026-12-20に元の実機で再実行済み。新規環境での手順全体は未検証。
- 別GPU世代・別ドライバー・別WSL環境での互換性と出力のビット一致は未確認。
- 歴史的主張（bootstrap実測、失敗系テスト等）はパッケージ内整合性の範囲で、ログ原本は未同梱。
