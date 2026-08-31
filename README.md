# LiquidSwap v1 (Aptos) — adversarial-audit finding verification

This repository holds the verification of finding **F-1** (LiquidSwap v1 Liquidity-Book composition-fee
mint/burn round trip).

**Verdict: F-1 is a FALSE POSITIVE — not exploitable, $0 at risk from the described path.**

Start with [`audit/VERIFICATION.md`](audit/VERIFICATION.md). Machine-checkable evidence is under
`audit/evidence/` (decompiled runtime bytecode, live view-call outputs, and re-runnable models);
`audit/commands.sh` reproduces the live checks and `audit/check_manifest.sh` verifies the evidence set.
