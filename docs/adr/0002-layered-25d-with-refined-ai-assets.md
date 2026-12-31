# Layered 2.5D visuals using refined AI-generated assets

We will deliver a **2.5D look using 2D assets** (layered parallax, angled sprites, depth scaling, and lightweight 2D sphere shading so the game *reads* as 3D without heavy 3D meshes) powered by **AI-generated source assets that undergo mandatory human refinement** (downscaling to virtual pixel sizes, locked color palette, sprite atlases ≤ 2048 px, consistent character portraits, and custom non-emoji UI). Real `.ogg`/`.mp3` audio files will be used rather than procedural code synthesis.

## Considered Options

- **Hybrid 3D + 2D pixelation shader + normal maps (original `gdd-v1.md`)**: Rejected for the web prototype because keeping 3D modules bloats the Godot 4 WebAssembly export (~38–42 MB raw / ~7.5–10 MB compressed), triggers WebGL2 `Compatibility` lighting/HDR-banding quirks, and carries high debugging risk for a beginner solo dev on CrazyGames mobile (≤ 20 MB initial) and Playgama partners (YouTube Playables ≤ 30 MB).
- **Raw, unedited AI art pasted straight into Godot**: Rejected because Playgama explicitly rejects fully AI-generated games without substantial human refinement (`4.3.1–4.3.3`), high-res AI PNGs exhaust mobile RAM when decoded to RGBA, and inconsistent art (e.g., Dr. Nara portrait drift in concept mockups) worsens Steam review sentiment.

## Consequences

- Concept images in `docs/mockup-ui/` serve strictly as **mood and composition reference**, not final sprites.
- Because pure AI outputs lack U.S. copyright protection and carry a Steam disclosure requirement (*Pre-Generated AI Content*), budget a **key-art polish/rework pass** (Steam Capsule, primary hero rig, UI icons) if web earnings fund Steam launch.
- Always test WebGL2 builds early with Brotli/Gzip sizes and mobile memory budgets (< 300–500 MB mobile, < 2 GB Playgama startup cap), including dithering on dark nebula gradients to avoid banding without HDR.
