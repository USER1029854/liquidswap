# findings.md — LiquidSwap v1 (Aptos, Liquidity Book)

Verification of the handed finding F-1. Dollar figures re-derived from live balances read at head
(`evidence/deployment/live/`).

## F-1 — Composition-fee mint/burn round trip — **REFUTED (not a finding)**

- **Proof state:** REFUTED. Deployment-grounded (decompiled runtime bytecode + live view-function
  executions + validated arithmetic model).
- **Claimed:** `[UNPROVEN][Low]`, "$1,885 at risk", ~$1.27 profit via public `add_liquidity` +
  `remove_liquidity` on the USDC/USDT/X5 pool active bin.
- **Reality:** the round trip is a **net loss** (≈ −1 stablecoin micro-unit per iteration; larger
  deposits lose proportionally more) with **no beneficiary**. Dollar at risk from this path: **$0.**
- **Root cause of the false positive:** F-1 reads the 3rd return of
  `router::get_shares_and_effective_amounts_in` (`=1` for a 26-unit deposit) as the amount *consumed*.
  It is the **refund**. The money path (`pool::mint`→`mint_bins`→`update_bin`) consumes the raw
  `compute_effective_amounts_in` value (`=25`); a 26-unit deposit therefore costs **25**, mints 24
  shares, and burning them returns 24 of the other token — a loss.
- **Decisive live evidence:** depositing **1 unit mints 0 shares**; **25 units are required to mint 24
  shares** (`evidence/deployment/live/sweep_shares.txt`). Mint/burn of 25 returns 24, identical to the
  real swap `get_amount_out(25,false)=24` — no advantage, double the gas.
- **Fix:** none required for safety. Optional correctness fix: make
  `router::get_shares_and_effective_amounts_in` return the effective (consumed) amounts, not the
  refund, to match `pool::get_shares_and_effective_amounts_in` (read-only quoting bug; not fund-
  affecting).
- **Falsifier:** show the deployed `pool::mint` consumes the router-reduced value (1) rather than the
  internal raw value (25). Contradicted by `decompiled/pool.mv.move:908`, the live `ay=25→24 shares`
  sweep, and swap-rate parity.

## Verdict
No exploitable path found in the reviewed mint/burn/composition-fee logic of the LiquidSwap v1 LB
USDC/USDT pool. F-1 as written is a false positive. See VERIFICATION.md for the full trace, the
neighbor-bin (8388610) and aggregation analyses, and scope caveats.
