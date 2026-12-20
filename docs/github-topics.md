# GitHubリポジトリ設定（2026-12-20確定）

- リポジトリ名: `Aurelia-Rattle`
- 予定URL: https://github.com/kazurockun/Aurelia-Rattle （未作成。公開時に作成し、説明文・Topicsを設定する）
- 説明文: 「RattleからCUDA Driver APIを直接呼び出し、PTXでGPUレンダリングする実験。C++/HLSL版Aureliaと同居」
- Topics: `rattle` `cuda` `ptx` `gpu` `ffi`

## 検討時の候補（記録）

当初は `direct3d11` `hlsl` `compute-shader` `procedural-generation` `shader` `ffmpeg` `nvenc` `wsl2` `cpp` `rendering` 等も候補だったが、実験の主題（Rattle・CUDA・PTX・FFI）に絞って上記5件に確定した。`ray-tracing` は独自版が解析的描画であり誤解を招くため外し、`formal-verification` は独自版が未証明のため外した。
