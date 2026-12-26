# PZ Memory Optimizer — Viewpoint Edition

A diagnostic-first Project Zomboid Build 42 mod, initially targeting Single Player.

## Current status

**Version:** 0.1.0 — Diagnostic Core (early development)

The first milestone adds a low-frequency diagnostic sampler:
- Lua memory usage via a protected, read-only `collectgarbage("count")` query when the runtime exposes it.
- Change in reported Lua memory between samples.
- Game tick rate, explicitly not presented as FPS.
- A bounded in-memory sample history (up to 120 samples).
- Console summaries in the game's log.

## Safety principles

- No forced garbage collection.
- No deletion or mutation of objects owned by other mods.
- No monkey-patching of Project Viewpoint or other mods.
- No claim of GPU/VRAM monitoring from Lua unless a supported game API is verified.
- Measurements are diagnostic signals, not proof that a particular mod leaks memory.

## Build 42 installation layout

Copy this repository's mod folder contents into a local mod directory so that `42/mod.info` is directly inside the mod folder. The Lua file is loaded from `42/media/lua/client/PZMemoryOptimizer/`.

## In-game verification

1. Enable **PZ Memory Optimizer - Viewpoint Edition** in the Build 42 Mods menu.
2. Start a Single Player save.
3. Open the game's console log and look for lines prefixed with `[PZMO]`.
4. Leave the game running for at least one minute to collect periodic samples.

The mod has not yet been runtime-tested inside Project Zomboid. Please report the exact Build 42 version and attach the relevant `console.txt` lines if an error occurs.

## Roadmap

- 0.1.0 — Diagnostic core and bounded sample history.
- 0.2.0 — Mod activity analyzer and event instrumentation.
- 0.3.0 — Safe optimization controls, only where measurable and reversible.
- 0.4.0 — Project Viewpoint-focused diagnostics after API/source verification.
- 1.0.0 — Stable release after in-game testing.

## Important limitations

Lua-side memory readings do not represent total Java heap, GPU memory, or VRAM. A high GPU utilization reading alone does not establish a fault. More complete GPU/renderer diagnostics may require engine-level telemetry unavailable to ordinary Lua mods.
