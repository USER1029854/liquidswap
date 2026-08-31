# Verification — LiquidSwap v1 (Liquidity Book) finding F-1

**Target:** LiquidSwap (Aptos), Liquidity-Book "v1" DEX
**Verdict on F-1 (`[UNPROVEN] [Low]` composition-fee mint/burn round trip): NOT A FINDING — FALSE POSITIVE.**
The described public `add_liquidity` + `remove_liquidity` round trip is a **net loss** to the actor
(≈ −1 stablecoin micro-unit per iteration, plus gas), with **no beneficiary**. It fails the
economic-finding test in CORE.md §8: the actor ends with *less* than they put in, and no value is
transferred from other LPs to anyone.

---

## Deployment binding (what was audited)

- **Code (modules):** `0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85`
  (`pool`, `router`, `bin_helper`, `fees_helper`, `entry`, `oracle`, `bin_steps`, …). This is the
  bin-based Liquidity-Book DEX the finding cites; module/function names match F-1's `*.mv.move` files.
- **State (Pool resources & reserves):** resource account
  `0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883`.
- **Pool in the finding:** `Pool<0xf22bede…::asset::USDC, 0xf22bede…::asset::USDT, bin_steps::X5>`,
  active bin `8388611`.
- **Chain / pin:** Aptos mainnet. Live reads taken at head `ledger_version` in
  `evidence/deployment/live/pinned_head.json`. Bin `8388611` reserves at head are
  `922626431` X / `3167199` Y with share supply `890364874` — **identical to F-1's pinned numbers**
  (the state is stable across the finding's pin `7010063133` and head).
- **Source binding:** no verified source on-chain; runtime bytecode was decompiled with
  `aptos move decompile` (Revela) — same tool/`.mv.move` naming as F-1. Bytecode + decompilations are in
  `evidence/deployment/bytecode/` and `evidence/deployment/decompiled/`.

---

## What F-1 got right

1. `fees_helper::get_composition_fee(amount, fee) = amount·fee·(fee+1e18) / 1e36` **floors to 0** for
   small amounts. With this pool's total fee ≈ `3e14` (0.03%), `get_composition_fee(25, 3e14) =
   floor(0.0075) = 0`. (`decompiled/fees_helper.mv.move:51`.)
2. Because the composition fee is 0, the `if (_v12)` re-block in `pool::update_bin` (which would
   re-price shares and take a protocol fee) **is skipped**. (`decompiled/pool.mv.move:873–896`.)
3. The two live view calls it cites reproduce exactly:
   `router::get_shares_and_effective_amounts_in(922626431,3167199,0,26,18474428027184014235,890364874)`
   → `["24","0","1"]`, and `router::get_amounts_out_from_shares_burn(922626431,3167200,24,890364898)`
   → `["24","0"]`. (`evidence/deployment/live/view_*_findingargs.json`.)

## Why it is nonetheless not exploitable — the inverted number

F-1 reads the **third return** of `router::get_shares_and_effective_amounts_in` (`= 1` for a 26-unit
deposit) as *"the amount actually consumed"*, concluding: pay 1 Y, mint 24 shares, burn for 24 X ⇒
`+24 X / −1 Y` profit. That third value is **not** the amount consumed — it is the **refund**.

Two functions compute the same `bin_helper::compute_effective_amounts_in(...) = (0, 25)` and then
diverge:

| function | returns | file:line |
|---|---|---|
| `router::get_shares_and_effective_amounts_in` (view, used by F-1) | `(shares, ax−0, ay−25) = (24, 0, 1)` | `decompiled/router.mv.move:121–124` |
| `pool::get_shares_and_effective_amounts_in` (internal, used by the money path) | `(shares, 0, 25)` (raw) | `decompiled/pool.mv.move:418–419` |

The **money path** is `entry::add_liquidity → router::add_liquidity → pool::mint → mint_bins →
update_bin`. `update_bin` consumes the **raw** value: `reserves_y += _v9` where `_v9 = 25`
(`decompiled/pool.mv.move:908`), and `mint` refunds only `input − consumed = 1`
(`decompiled/pool.mv.move:494–501`). So a 26-unit deposit **consumes 25 Y** (not 1) to mint 24 shares;
burning those 24 shares returns 24 X. Net per round trip: **+24 X / −25 Y ≈ −1 micro-unit (a loss).**

### Behavioral proof on the live deployment (no simulation needed)

Sweeping the deposit through the deployed calculator (`evidence/deployment/live/sweep_shares.txt`):

```
ay=1  -> shares=0     # depositing 1 unit mints ZERO shares — F-1's "1 unit -> 24 shares" is false
ay=25 -> shares=24    # you must actually deposit 25 units to mint 24 shares
ay=26 -> shares=24, 3rd=1   # the "1" is the refund (26-25), not the cost
```

- **F-1's premise ("1 micro-USDT of effective input mints 24 shares") is directly contradicted:**
  1 unit → 0 shares; 25 units → 24 shares.
- Every round trip nets ≤ 0: `+24 X/−25 Y`, `+49 X/−50 Y`, `+99 X/−100 Y`
  (`evidence/model/verify_roundtrip.py`, cross-validated against live views).
- Even viewed as the *real* Liquidity-Book "free-swap via imbalanced mint" vector: mint/burn of 25
  returns 24 X, **identical** to the pool's actual swap `get_amount_out(25,false) → 24`
  (`evidence/deployment/live/swap_25_false.json`) — same output, double the gas. No advantage.

## The 52,040× aggregation and the dollar figures

- F-1 multiplies one (mis-signed) round trip by 52,040 assuming static, repeatably-profitable state.
  Under correct accounting each iteration **loses** ~1 micro-unit, so N iterations lose ~N micro-units.
  Executing 52,040 iterations is 104,080 Aptos transactions — on the order of **hundreds of dollars of
  gas to lose ~$1.27 of principal**.
- **"$1,885.007085 at risk"** ≈ the summed reserves of the two named bins ($925.8 in 8388611 + $959.2
  in 8388610). Nothing is at risk: no deposit amount yields a profitable exit (`evidence/model/fuzz.py`
  scans the active bin; all nets ≤ 0).
- The **neighbor bin 8388610** scenario relies on the *same* refund/consumption inversion, and
  additionally requires a **promotion swap** (F-1's own `get_amount_in` quote ≈ 3,163,244 micro-USDT
  of unrecoverable cost) that F-1 explicitly excludes from the P&L. Round trips on 8388610 (all-Y,
  supply 865041170) are also value-conserving-minus-rounding — not profitable.

## Root-cause note for the team (not a theft finding)

`router::get_shares_and_effective_amounts_in` returns the **refund** in the slots documented/used as
"effective amounts in", the inverse of the internal `pool::get_shares_and_effective_amounts_in`. This
is a **read-only quoting helper** (used by frontends/SDKs); it does **not** touch the money path, so it
cannot be used to extract value. It is a correctness/UX bug worth fixing (a wrong quote), not a
vulnerability.

## Reachability gate (CORE.md §8)

- **Economic finding?** No — the actor ends with *less* than deposited (attacker take is negative).
- **Beneficiary?** None — value is not moved from LPs to anyone; the tiny rounding remainder favors the
  pool/remaining LPs, not the round-tripper.
- Fails the "attacker walks away with more than they put in" test, and is not the
  "value moved from users to a beneficiary" case either.

## Confidence & what would overturn this

High confidence. The refutation rests on: the deployed runtime bytecode (decompiled `update_bin`,
`mint`, `mint_bins`, and the router-vs-pool divergence), and live executions of the deployed view
functions (the deposit sweep and the swap comparison). It would be overturned only by showing the
deployed `pool::mint` consumes the router's reduced value (1) rather than the internal raw value (25) —
contradicted here three independent ways (decompiled `update_bin:908`, the live `ay=25→24 shares`
sweep, and the swap-rate parity).
