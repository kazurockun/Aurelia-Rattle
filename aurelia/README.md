# Aurelia

C++ / Direct3D 11 による汎用映像エンジン（継続開発）。夕暮れの海と環のある天球儀を、外部素材なしにコードだけで描き、3840×1620・30 fps・12秒のH.264動画に書き出します。

![Aurelia](../assets/aurelia.jpg)

| ファイル | 役割 |
|---|---|
| `renderer.cpp`（191行） | D3D11デバイス作成、計算シェーダー実行、RGBA読み戻し、FFmpeg子プロセスへのパイプ書き込み（NVENC、失敗時はlibx264再試行） |
| `Sunset.hlsl`（459行） | 計算シェーダー本体（8×8スレッド）。球・環・小球・夕日・海面反射 |
| `build.cmd` | Visual Studio 18 Community のx64環境でビルド |
| `Render.cmd` | ビルド＋本番描画の入口 |

```powershell
.\Render.cmd
```

出力: `build/Aurelia.exe`、`out/final-*/Aurelia.mp4`。

前提: Visual Studio 18 Community（パス固定）、Windows SDK、`C:\ffmpeg\bin\ffmpeg.exe`（NVENC対応ビルド、パス固定）。詳細と注意点は [../docs/reproduction.md](../docs/reproduction.md)、測定値は [../docs/benchmarks.md](../docs/benchmarks.md) を参照してください。動画本編はGitHub Releasesで配布します。
