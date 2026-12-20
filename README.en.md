# Aurelia-Rattle

An experiment calling the CUDA Driver API directly from Rattle and rendering on the GPU with PTX, alongside the C++/HLSL version, Aurelia.

Procedural sunset seascapes with a ringed planet, rendered entirely from code — plus the R&D environment behind one of them.

![Aurelia-Rattle film still: a tilted ring's shadow falls on the planet, sunset reflected on the sea](assets/rattle-film.jpg)

**The films (3840×1620, 30 fps, 12 s, silent) are distributed via GitHub Releases**, not Git, due to their size. See [docs/release-notes-v0.1.0.md](docs/release-notes-v0.1.0.md) (Japanese).

> **License**: Original code is under the [Apache License 2.0](LICENSE); original media, documentation, and measurement data are under [CC BY 4.0](LICENSE-MEDIA.md). See [LICENSES.md](LICENSES.md) for scope and [docs/licenses-third-party.md](docs/licenses-third-party.md) for third-party material (both in Japanese).

> **AI development disclosure**: The code, documents, and media were developed and verified by AI agents (parent agent `gpt-6.3-astra`, reasoning `high`, 21 child agents) under human direction and approval. Details are in chapter 7 of the technical report.

## The two works

### Aurelia (`aurelia/`) — C++ / Direct3D 11 renderer (ongoing development)

Built first on Windows. `renderer.cpp` creates a Direct3D 11 device; the `Sunset.hlsl` compute shader (8×8 threads) draws a deep-blue sphere with a golden ring and small moon, the setting sun, and its reflection on the sea. Frames are read back to the CPU and piped to FFmpeg (NVENC) as a 3840×1620, 30 fps, 360-frame H.264 film. No external assets, no Blender.

![Aurelia: deep-blue sphere, golden ring, small moon, sunset reflection](assets/aurelia.jpg)

### Aurelia-Rattle (`aurelia-rattle/`) — R&D environment

An experiment connecting Anthropic's research-preview language [Rattle](https://github.com/anthropics/rattle) (pinned to its initial public commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, Apache-2.0) to an RTX 4070: Rattle was bootstrapped from source on WSL2 (3 h 49 min 12 s), and a Rattle host program calls the CUDA Driver API via `unsafe extern "C"` to run a hand-written PTX kernel. Includes a still version (1920×1080) and a film version (`film/`, 3840×1620, 360 frames). The custom host and PTX are **unproved** (`link --unproved`) with no formal guarantees. Never feed it untrusted PTX — it executes PTX from stdin on the GPU.

## Quick start

Read [docs/reproduction.md](docs/reproduction.md) (Japanese) first. The scripts contain hard-coded environment-specific paths (`C:\ffmpeg\bin\ffmpeg.exe`, Visual Studio 18 Community, WSL distro name `Ubuntu`, etc.) and will not run as-is in a different environment. The published `run.ps1` scripts were re-run end-to-end on the original machine on 2026-12-20 (still 1920×1080; film 3840×1620, 30 fps, 360 frames, 12.000 s; PowerShell 7 required). A fresh-environment rerun of the full procedure has not been done.

```powershell
.\aurelia\Render.cmd                                   # Aurelia film (Windows)
pwsh -NoProfile -File .\aurelia-rattle\run.ps1        # Rattle still (needs built Rattle env)
pwsh -NoProfile -File .\aurelia-rattle\film\run.ps1   # Rattle film
```

## Documentation

Most documentation is in Japanese: [technical report](docs/technical-report.md), [reproduction guide](docs/reproduction.md), [benchmarks](docs/benchmarks.md), [baseline record](docs/baseline.md), [measurement CSVs](docs/data/), [architecture diagram](docs/architecture.svg).
