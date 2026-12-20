# v0.1.0 リリースノート案

> これは初回リリース（タグ `v0.1.0`）のノート案です。ライセンスはコードApache-2.0、メディア・文書CC BY 4.0で確定済みです（2026-12-20）。動画と原寸PNGは大容量のためGit管理外とし、本Releaseの添付ファイルとして配布します（動画配布先は2026-12-20にGitHub Releases添付で確定）（aurelia.mp4 は108,175,430 B＝約103.2 MiBで、GitHubリポジトリの単一ファイル上限100 MiBを超えるため）。

## 概要

夕暮れの海と環のある惑星をコードだけで描く2作品の初回公開です。

- **Aurelia**: C++ / Direct3D 11 汎用映像エンジン（継続開発）。3840×1620・30 fps・12秒・無音のH.264動画。
- **Aurelia-Rattle**: Anthropicの研究プレビュー言語Rattle（初回公開コミット `3237c1496bb7566637d2bacf51c67d8c984d4e56` 固定）をWSL2で構築し、Rattle製ホスト＋手書きPTXでRTX 4070を駆動する研究開発環境。静止画版と動画版。

コード・文書・測定データはリポジトリ本体に、動画・原寸PNG・研究資料ZIPは本Releaseにあります。開発はAIエージェントによるものであることを開示しています（README参照）。公開版 `run.ps1` は2026-12-20に実機でエンドツーエンド再実行済みです（静止画1920×1080、動画3840×1620・30fps・360フレーム・12.000秒。PowerShell 7必須（`#requires 7.0`、5.1では実行不可））。

## 配布物一覧

| ファイル | 内容 | サイズ | SHA-256 |
|---|---|---:|---|
| `aurelia.mp4` | Aurelia本編。3840×1620・30 fps・360枚・12.000秒・H.264 High・無音 | 108,175,430 B | `85705cd7c9b54eb9eccc23a42ee033fca2480bc070315e68428a202735bb6685` |
| `rattle-film.mp4` | Aurelia-Rattle本編。同仕様 | 84,038,367 B | `159d947e1f7dffc6ec6534d56d925b625107505505f098b7744da6e18fd59811` |
| `aurelia.png` | Aurelia中間フレーム（第180フレーム、3840×1620、画素完全一致を検証済み） | 4,531,705 B | `711c3f80457c7053a923651c6c78a1d63a54b40214d214e3f2b42711de469b60` |
| `rattle-film.png` | Aurelia-Rattle中間フレーム（第180フレーム、3840×1620、同上） | 5,539,486 B | `27703e55a043b4b5930a782db7069227e3977ff1ca0d12d602b54c69be45a6e6` |
| `rattle-still.png` | Aurelia-Rattle静止画版（1920×1080） | 2,795,293 B | `0dbcd83f829a2c6fa678d8b7cddb6f044a9029e9316b425feb5cbf65104a67ee` |
| `room.png` | 公式シーン `room` 生成画像（1920×1080。原典Anthropic PBC、Apache-2.0） | 4,170,147 B | `aeba0f4c13f4a367b17fb58e00dacda551b9793cce54d62d9eedf78bd3dc989f` |
| `town.png` | 公式シーン `town` 生成画像（1920×1080。同上） | 2,501,929 B | `568a555e3aaa9bc22021f24597a5aa4fb3cf91303db9ed753868004b781cddf6` |
| 研究資料ZIP（`Aurelia-Public.zip`） | 元の研究資料パッケージ一式（技術レポート・ソース・データ・メディア・構成図） | — | `6000e3d5214ff8dac35147f90ec90ec91cbfea13da9d44ab82b660a04cc8fe69` |
| `SHA256SUMS.txt` | 上記配布物のチェックサム一覧 | — | （添付時に生成） |

チェックサムの検証例:

```bash
sha256sum -c SHA256SUMS.txt
```

## 既知の制約

- ライセンス: コードはApache License 2.0、メディア・文書・測定データはCC BY 4.0（`LICENSE` / `LICENSE-MEDIA.md` / `LICENSES.md` 参照）。room / town 画像は原典Anthropic PBC・Apache-2.0で出所表示を維持。
- スクリプトには環境依存の絶対パス（`C:\ffmpeg\bin\ffmpeg.exe`、Visual Studio 18 Community、WSLディストリビューション名 `Ubuntu` 等）が固定されています。
- PTXは `.target sm_89`（RTX 4070）固定で、別GPU世代での互換性は未確認です。
- 独自ホストとPTXは未証明（`link --unproved`）です。信頼できないPTX入力を渡さないでください。
- 両動画とも色変換行列はBT.709ですが、原色・伝達特性は `unknown` です。
