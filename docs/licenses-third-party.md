# 第三者ライセンス確認

独自コードはApache License 2.0、独自メディア・文書はCC BY 4.0です（[LICENSES.md](../LICENSES.md)）。本書は第三者由来の部分の扱いを整理したものです。法的な助言ではありません。

| 対象 | 扱い | 備考 |
|---|---|---|
| Rattle（anthropics/rattle、Apache-2.0） | コード自体は未同梱。初回公開コミット `3237c1496bb7566637d2bacf51c67d8c984d4e56` で固定し、リンクを明記 | 生成した `app` バイナリは未同梱のため、標準ライブラリのリンクに関する配布義務は現状発生しません。将来バイナリを配布する場合はApache-2.0の条件（ライセンス文・NOTICEの同梱等）を別途確認すること |
| room / town 画像（`assets/room.jpg`、`assets/town.jpg`、原寸PNGはReleases配布） | 公式シーン定義から今回の環境で生成。原典はAnthropic PBC、公式リポジトリのLICENSEはApache-2.0 | 出所表示を本書と技術レポートに置いています。生成画像の再配布がApache-2.0の条件にどう当たるかは解釈の余地があるため、公開時にライセンス文の同梱（例: `docs/third-party/apache-2.0.txt`）を検討してください（現時点では未同梱） |
| sunset-shader / UnrealEngineSkyAtmosphere / DirectX SDK Samples | 参照のみ、コードの取り込みなし（技術レポート第7.2章） | 取り込みがなければライセンス義務は生じません。参照先ライセンスの確認記録があるとより堅くなります（未整備） |
| FFmpeg（essentials_build） | 外部バイナリを子プロセスとして利用、未同梱。libx264フォールバックあり | 現状は問題ありません。将来 `ffmpeg.exe` を同梱配布する場合は、そのビルドのライセンス（GPL要素を含む可能性）への対応が別途必要です |
| NVIDIAドライバー / libcuda / NVENC | 実行時利用のみ、未同梱 | PTX/CUDAの名称使用は事実記述の範囲です |
| MSVC / Windows SDK / Direct3D 11 | ビルド・実行時利用のみ、実行ファイル未同梱 | — |
| 構成図SVGのフォント名 | font-family指定のみ、埋め込みなし | — |

## 出所表示（room / town）

`room`（午後の読書室）と `town`（島の町と列車）の画像は、Anthropic PBCのRattle公式レイトレーサー例のシーン定義（https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/ray_tracer/scenes/src ）から、開発環境で生成したものです。公式リポジトリのライセンスはApache License 2.0です（https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/LICENSE ）。
