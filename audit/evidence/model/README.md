# Arithmetic models

Faithful reimplementations of the DEPLOYED decompiled arithmetic, used to compute round-trip P&L.

- **`verify_roundtrip.py`** — self-contained, minimal. Reproduces the live router view `(24,0,1)` and
  computes the true round-trip net for the finding's exact scenario and a deposit sweep. **Exact** for
  the composition-fee-**zero** regime (the regime F-1 operates in): every primitive here is validated
  against a live deployed view call (`../deployment/live/`).
- **`model.py`** — same, with the finding's exact 26-unit case broken out step by step.
- **`fuzz.py`** — grid/edge scan of the active bin. Includes an approximate model of the composition-
  fee **re-block** (nonzero-fee regime). NOTE: the re-block branch is approximate — for two-sided
  deposits it can print a spurious negative `consumed` (e.g. `consumed=(-7,...)`); the real Move code
  would `u64`-underflow-abort on that path rather than produce value. This does not affect the
  conclusion: (a) the zero-fee regime is exact and shows losses, and (b) a nonzero composition fee only
  charges the depositor *more*, so it cannot create profit. All grid nets are ≤ 0.

Ground truth for exploitability is the live behavior in `../deployment/live/` (the deposit sweep and
swap-rate parity), which needs no model at all.
