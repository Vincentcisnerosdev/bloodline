<div align="center">
  <img src="assets/logo.png" alt="Bloodline Logo" width="128" />
  <h1>Bloodline</h1>
  <p><strong>A fast, pure-Blood raster-to-SVG vectorizer for logos, icons, and illustrations.</strong></p>
  <p>
    <img src="https://img.shields.io/badge/language-Blood%200.0.28-ef4444?style=flat-square" alt="Blood" />
    <img src="https://img.shields.io/badge/platform-Windows-0078d4?style=flat-square" alt="Windows" />
    <img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" alt="MIT License" />
  </p>
</div>

---

<p align="center">
  <img src="assets/ui-mockup.jpg" alt="Bloodline Desktop Studio Concept" width="850" />
</p>

## Why Bloodline?
**Bloodline** is a clean-room raster-to-SVG vectorizer whose core engine is written in **[Blood](https://github.com/anomalyco/blood)** (`pkg/image` + `pkg/kmeans`) with zero external C/Rust dependencies.

It ships with a native **Windows desktop studio** (`Bloodline.exe`) featuring:
- **50/50 side-by-side comparison** — Original Raster vs. Vectorized SVG preview.
- **Drag-and-drop** any PNG, JPG, WebP, BMP, or GIF straight onto the window.
- **Live zoom & pan** — scroll wheel zoom (`25%`–`800%`), hold left-click to drag, double-click to reset.
- **Preview backgrounds** — switch between **Dark Checker**, **Light Checker**, and **Custom Color** without baking it into the exported SVG.
- **Smart border flood-fill background removal** (`--remove-bg`) — strips connected outer white backgrounds while keeping interior white text, stars, and shapes intact.
- **Color Palette editor** — recolor, toggle visibility, or delete individual color layers with **Undo / Redo**.
- **Corner-safe smoothing & live sliders** — tune `Colors`, `Despeckle`, `Smoothness`, and `Corner Angle` with live **anchor point counts** in the status bar.

## Download (Windows)
Grab both executables from **[Releases](../../releases)**:
- **`Bloodline.exe`** (~41 KB) — the native Windows desktop studio (drag-and-drop, zoom/pan, **Nodes** overlay, live sliders, color palette editor).
- **`vectorize.exe`** (~1.5 MB) — the standalone pure-Blood CLI engine (also used automatically by `Bloodline.exe`).

Keep both `.exe` files in the same folder along with `desktop/desktop.ps1`, `desktop/bloodline.ico`, and `desktop/bloodline_logo.png`.

## Pipeline Architecture

```mermaid
flowchart LR
    A["Input Image\n(PNG / JPG / WebP)"] --> B["1. Decode\n(pkg/image)"]
    B --> C["2. K-Means Quantize\n(pkg/kmeans)"]
    C --> D["3. Despeckle\n(4-connected)"]
    D --> E["4. Flood-Fill BG\n(--remove-bg)"]
    E --> F["5. Contour Trace\n(saddle-safe)"]
    F --> G["6. Corner-Safe Smooth\n+ Closed RDP + Bézier"]
    G --> H["7. Clean SVG\n(evenodd paths)"]
```

## Quick Start (CLI)

```powershell
# Trace a logo with defaults
.\vectorize.exe logo.png out.svg logo

# Custom tuning flags
.\vectorize.exe logo.png out.svg logo --colors 8 --min-area 4 --simplify 1.2 --smooth 0.75 --corner 55 --remove-bg
```

### Presets
| Preset | Colors | Min Area | Simplify | Smoothness | Corner Angle |
|---|---:|---:|---:|---:|---:|
| `icon` | 4 | 2 px | 0.9 | 0.65 | 55° |
| `logo` | 8 | 4 px | 1.2 | 0.75 | 55° |
| `illustration` | 16 | 8 px | 1.6 | 0.75 | 60° |

## Project Structure

```text
bloodline/
├── assets/
│   ├── logo.png
│   └── ui-mockup.jpg
├── desktop/
│   ├── bloodline.ico
│   ├── bloodline_logo.png
│   └── desktop.ps1
├── src/
│   ├── package.blood
│   ├── quantize.blood      # K-means quantization + border flood-fill BG removal
│   ├── despeckle.blood     # 4-connected speckle noise removal
│   ├── trace.blood         # Saddle-safe directed boundary contour tracer
│   ├── curves.blood        # Corner-safe smoothing, closed RDP, Catmull-Rom Béziers
│   ├── svg_emit.blood      # Compact SVG 1.1 emitter (fill-rule="evenodd")
│   ├── main.blood          # CLI entrypoint & flags
│   └── vectorize_tests.blood
├── .gitignore
├── LICENSE
└── README.md
```

## Build & Test (Blood 0.0.28 on Windows)

From **x64 Native Tools Command Prompt for VS**:

```powershell
blood test src/
blood build vectorize.main -o vectorize.exe
```

## Author
Made by **Vincent Cisneros**.

## License
MIT © 2026 Vincent Cisneros
