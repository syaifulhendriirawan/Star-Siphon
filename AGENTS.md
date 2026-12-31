## Project context (Star-Siphon — Working Title)

The developer is a **beginner in Godot 4**: explain game-dev and Godot terms briefly in plain Indonesian when introducing them. Always reply in Indonesian unless asked otherwise.

### Design & decision docs (read before proposing features, architecture, or code)

- **Active GDD (source of truth)**: `docs/GDD/gdd-v2-web-prototype.md` — web-first Playgama & CrazyGames prototype (`Godot 4`, `GDScript`, `Compatibility/WebGL2`, Layered 2.5D + refined AI assets, Earth Quota split + 1-of-3 Mutation Perks, 8-week scope).
- **Archived full-Steam vision**: `docs/GDD/gdd-v1.md` — consult only when scoping the post-validation Steam release; **defer to `gdd-v2-web-prototype.md` and `docs/adr/` on any conflict**.
- **Market & portal facts**: `docs/research/market-research-steam-itch.md` (Steam/itch benchmarks, name collision warning on `Star Siphon` / `Aether Relay`) and `docs/research/web-portals-and-ai-policy.md` (CrazyGames, Playgama rules `1.5.2`/`1.6.8`/`3.2.1`/`3.3.2`/`4.3.x`, AI disclosure, Godot 4 Web `Sample` audio & WASM limits).
- **Visual mood references**: `docs/mockup-ui/` (mood/composition only, **not** final assets) and `docs/ui-references/upgrade.png`.

### Agent skills

### Issue tracker

GitHub Issues via `gh` CLI (`syaifulhendriirawan/Star-Siphon`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five canonical roles (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context (`GLOSSARY.md` + `docs/adr/` at the repo root). See `docs/agents/domain.md`.

### Godot 4.8 headless testing & CLI guardrails

- Run the headless test suite via `pwsh -File game/tests/run_tests.ps1` (supports `-Filter <name>`, `-SelfTestFail`, and enforces a hard 60s process timeout + log error scan).
- **NEVER pass `--eval` to `godot`**: Godot 4.8 does not have an `--eval` flag; it silently ignores unknown flags and launches `run/main_scene` in an infinite headless loop until killed.
- **ALWAYS bound every `godot --headless` call** with `--script ...`, `--import`, `--export-pack`, or `--quit` / `--quit-after <frames>`, and set `NotificationTimeoutSeconds` (45–60s) on agent shell commands invoking Godot so unexpected hangs wake immediately.
- **Do not pipe `godot --headless` into `Select-Object -First N`**: redirect stdout/stderr to a temporary log file and inspect `$LASTEXITCODE` directly.
- Keep `game/export_presets.cfg` single-threaded with `variant/thread_support=false` (not `threads/enabled`) and keep `tests/*` + `scripts/platform/fake_platform_bridge.gd*` in `exclude_filter`.
