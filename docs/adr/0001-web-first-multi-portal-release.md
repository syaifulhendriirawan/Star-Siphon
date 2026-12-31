# Web-first multi-portal release before Steam

We will build and ship a playable web version first to **Playgama** and **CrazyGames** using **Godot 4 + GDScript + Compatibility (WebGL2)**, and only commit to the expanded paid **Steam** release (\$4.99 target) after validating retention and gathering seed capital toward Steam Direct (\$100) and polish. Platform-specific saving, ads, audio gating, and external links must live behind small adapter layers so one codebase exports cleanly to Playgama, CrazyGames, and Steam without mixing SDKs.

## Considered Options

- **Steam-first (4-month solo schedule in `gdd-v1.md`)**: Rejected because a beginner solo dev faces high scope risk, \$100 upfront Steam Direct cost, and ~66% of Steam releases earn under \$1,000 gross without validated demand.
- **itch.io-only web prototype**: Rejected as the sole web target because itch.io browser players typically expect free/PWYW access and generate little direct revenue for funding Steam; itch.io may still supplement validation later.
- **Godot 4 with C# / .NET**: Rejected because Godot 4 C# cannot export to Web.
- **Single-portal exclusivity**: Rejected because Playgama and CrazyGames are non-exclusive with each other (Playgama does not submit to CrazyGames) and neither conflicts with Steam or Steam Next Fest.

## Consequences

- **One-hand / touch + 1:1 responsive design** is mandatory from prototype day 1 (no `Esc` key dependency; controls adapt across mouse, keyboard, and touch).
- **Audio cannot rely on Web `Sample` bus effects or procedural synth beeps**: Playgama rule `3.3.2` requires real `.ogg`/`.mp3` files, and Godot 4.3+ single-threaded Web `Sample` mode disables bus filters (so GDD Beat 2's *low-pass filter* must use volume fade or pre-filtered `.ogg` assets on Web).
- **Saves cannot call `user://` or `localStorage` directly** on Playgama (`3.2.1`) or CrazyGames (*Data Module*); all saves go through a single `SaveAdapter`.
- **Web monetization cannot gate early fun**: no midgame ads in the first 3–5 minutes; prioritize opt-in rewarded ads; strip all web ad SDKs cleanly for the Steam build.
- **Seed-funding expectation is realistic, not guaranteed**: both CrazyGames (€100) and Playgama (\$100) have minimum payout thresholds, so retention KPIs (e.g., ≥ 8–10 min average playtime) govern go/no-go even if payouts take months.
