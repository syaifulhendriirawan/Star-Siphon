# Earth Quota split economy and Mutation Perk draft

We will use a single currency (**Aether Energy**, refined from **Star Shards**) split strategically by the player between paying a recurring **Earth Quota** every 3 **Siphon Runs** (via **Orbital Strike**) and buying a compact set of 8–9 base upgrades. Paying an **Earth Quota** on time advances **Planet Restoration**, dims the nebula, and offers a **1-of-3 Mutation Perk** draft; missing it triggers a soft **Blackout** reset that preserves 100% of **Legacy Points** and discovered biomes (with an optional 1×/cycle "+1 Run" rewarded ad on Web).

## Considered Options

- **"Strike = Cash-In" single-flow economy**: Rejected because it removes the strategic tension of allocating energy between saving the planet and powering up the rig.
- **Large Nodebuster-style skill tree**: Rejected because player feedback shows node-grid clones cause fatigue when most nodes are mandatory flat stat bumps (`+5%`) with no real choice or replay loop.
- **Unfair 50/50 gamble minigames (criticized in *Bills Must Be Paid* Steam reviews)**: Rejected to keep **Cozy Tension** intact and avoid frustrating random losses.

## Consequences

- **One economy, zero confusion**: removes `Credits` and `$` symbols from draft `gdd-v1.md` and `docs/mockup-ui/3.png`.
- **Save schema** must persist both per-cycle state (`quota`, `runs_left`, `aether_energy`, base upgrades, active perks) and permanent state (`legacy_points`, `discovered_biomes`, best restoration).
- **Web prototype pacing** targets 30–45s runs, first **Orbital Strike** within 45–60s, ~2 min per quota cycle, and a satisfying Act 1 mini-ending at 5 paid quotas (~12–15 min) plus replay/endless play to meet CrazyGames/Playgama retention KPIs.
- **Replayability** is built in from day 1 through **Mutation Perk** variety and **Legacy Points**, addressing the common "ends abruptly with no prestige loop" critique of short incrementals.
