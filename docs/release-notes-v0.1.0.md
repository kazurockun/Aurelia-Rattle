## 概要

夕暮れの海と環のある惑星をコードだけで描く2作品の初回公開です。

- **Aurelia**: C++ / Direct3D 11 汎用映像エンジン（継続開発）。3840×1620・30 fps・12秒・無音のH.264動画。
- **Aurelia-Rattle**: Anthropicの研究プレビュー言語Rattle（初回公開コミット `3237c1496bb7566637d2bacf51c67d8c984d4e56` 固定）をWSL2で構築し、Rattle製ホスト＋手書きPTXでRTX 4070を駆動する研究開発環境。静止画版と動画版。

コード・文書・測定データと静止画プレビュー（JPEG）はリポジトリ本体に、動画2本は本Releaseの添付ファイルにあります。開発はAIエージェントによるものであることを開示しています（README参照）。公開版 `run.ps1` は2026-12-20に実機でエンドツーエンド再実行済みです（静止画1920×1080、動画3840×1620・30fps・360フレーム・12.000秒。PowerShell 7必須（`#requires 7.0`、5.1では実行不可））。

## 配布物一覧

| ファイル | 内容 | サイズ | SHA-256 |
|---|---|---:|---|
| `aurelia.mp4` | Aurelia本編。3840×1620・30 fps・360枚・12.000秒・H.264 High・無音 | 108,175,430 B | `85705cd7c9b54eb9eccc23a42ee033fca2480bc070315e68428a202735bb6685` |
| `rattle-film.mp4` | Aurelia-Rattle本編。同仕様 | 84,038,367 B | `159d947e1f7dffc6ec6534d56d925b625107505505f098b7744da6e18fd59811` |
| `SHA256SUMS.txt` | 上記動画2本のチェックサム一覧 | — | — |

チェックサムの検証例（動画2本と `SHA256SUMS.txt` を同じフォルダに置いて実行）:

```bash
sha256sum -c SHA256SUMS.txt
```

## 既知の制約

- ライセンス: コードはApache License 2.0、メディア・文書・測定データはCC BY 4.0（`LICENSE` / `LICENSE-MEDIA.md` / `LICENSES.md` 参照）。room / town 画像は原典Anthropic PBC・Apache-2.0で出所表示を維持。
- スクリプトには環境依存の絶対パス（`C:\ffmpeg\bin\ffmpeg.exe`、Visual Studio 18 Community、WSLディストリビューション名 `Ubuntu` 等）が固定されています。
- PTXは `.target sm_89`（RTX 4070）固定で、別GPU世代での互換性は未確認です。
- 独自ホストとPTXは未証明（`link --unproved`）です。信頼できないPTX入力を渡さないでください。
- 両動画とも色変換行列はBT.709ですが、原色・伝達特性は `unknown` です。
