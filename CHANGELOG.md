# Changelog

このプロジェクトの notable な変更を記録します。形式は [Keep a Changelog](https://keepachangelog.com/ja/1.1.0/) に概ね沿い、バージョンは [Semantic Versioning](https://semver.org/lang/ja/) を目安とします。

## [Unreleased]

### Added
- GitHub公開用リポジトリ構成の整備（Aurelia / Aurelia-Rattle を同一リポジトリに配置）
- 日本語README・英語README、技術レポート、再現手順、ベンチマーク要約、ベースライン記録
- プレビュー画像（1280px幅JPEG）を `assets/` に配置。動画・原寸PNGはGitHub Releases配布とする方針を明記

### Notes
- ライセンス確定（2026-12-20）: コードはApache License 2.0（`LICENSE`）、メディア・文書・測定データはCC BY 4.0（`LICENSE-MEDIA.md`）。対象範囲は `LICENSES.md`
- ソースファイルは研究資料パッケージから無改変でコピー。最適化・機能追加は行っていない

## [0.1.0] - 未公開（案）

### Added
- Aurelia（C++ / Direct3D 11）: 3840×1620・30 fps・12秒の夕景動画を生成するレンダラー（`renderer.cpp` 191行、`Sunset.hlsl` 459行）
- Aurelia-Rattle: Rattle製ホスト＋手書きPTXによるRTX 4070描画。静止画版（1920×1080）と動画版（3840×1620・360枚）
- 技術レポート、測定データCSV（63行）、構築時観測（27件）、構成図SVG
- 動画・原寸PNG・研究資料ZIPをGitHub Releasesで配布（チェックサム付き）
