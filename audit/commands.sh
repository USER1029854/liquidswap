#!/usr/bin/env bash
# Reproduce the F-1 verification. Requires: curl, jq, python3, and aptos CLI (for decompile).
set -euo pipefail
NODE=https://fullnode.mainnet.aptoslabs.com/v1
V1=0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85
POOLACC=0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883
USDC='0xf22bede237a07e121b56d91a491eb7bcdfd1f5907926a9e58338f964a01b17fa::asset::USDC'
USDT='0xf22bede237a07e121b56d91a491eb7bcdfd1f5907926a9e58338f964a01b17fa::asset::USDT'
X5="$V1::bin_steps::X5"

# 1. Enumerate LB modules (confirms pool/router/bin_helper/fees_helper exist at $V1)
python3 - <<PY
import json,urllib.request
r=json.load(urllib.request.urlopen("$NODE/accounts/$V1/modules?limit=200"))
print([m["abi"]["name"] for m in r])
PY

# 2. Download + decompile bytecode (aptos CLI bundles Revela). Example for pool:
#   curl -s "$NODE/accounts/$V1/module/pool" | jq -r .bytecode | ... > pool.mv
#   aptos move decompile --bytecode-path pool.mv   # -> pool.mv.move

# 3. Reproduce F-1's two exact view calls (deterministic pure calculators)
curl -s "$NODE/view" -H 'Content-Type: application/json' \
 -d "{\"function\":\"$V1::router::get_shares_and_effective_amounts_in\",\"type_arguments\":[],\"arguments\":[\"922626431\",\"3167199\",\"0\",\"26\",\"18474428027184014235\",\"890364874\"]}"   # -> ["24","0","1"]
curl -s "$NODE/view" -H 'Content-Type: application/json' \
 -d "{\"function\":\"$V1::router::get_amounts_out_from_shares_burn\",\"type_arguments\":[],\"arguments\":[\"922626431\",\"3167200\",\"24\",\"890364898\"]}"                                   # -> ["24","0"]

# 4. Live pool state (active bin, reserves) + the deposit sweep proving 1 unit -> 0 shares
curl -s "$NODE/view" -H 'Content-Type: application/json' -d "{\"function\":\"$V1::pool::get_active_bin_id\",\"type_arguments\":[\"$USDC\",\"$USDT\",\"$X5\"],\"arguments\":[]}"
for AY in 1 25 26; do
 curl -s "$NODE/view" -H 'Content-Type: application/json' \
  -d "{\"function\":\"$V1::router::get_shares_and_effective_amounts_in\",\"type_arguments\":[],\"arguments\":[\"922626431\",\"3167199\",\"0\",\"$AY\",\"18474428027184014235\",\"890364874\"]}"
done

# 5. Swap-rate parity + full refutation model
curl -s "$NODE/view" -H 'Content-Type: application/json' -d "{\"function\":\"$V1::pool::get_amount_out\",\"type_arguments\":[\"$USDC\",\"$USDT\",\"$X5\"],\"arguments\":[\"25\",false]}"   # -> ["24","0","1"]
python3 evidence/model/verify_roundtrip.py
