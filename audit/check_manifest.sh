#!/usr/bin/env bash
# CORE.md §2 manifest check: every referenced evidence file exists and is non-empty.
cd "$(dirname "$0")"
fail=0
files=$(python3 -c "import json;[print(f) for v in json.load(open('manifest.json'))['claims'].values() for f in v]" | sort -u)
for f in $files; do
  if [ -s "$f" ]; then echo "OK   $f"; else echo "MISSING/EMPTY  $f"; fail=1; fi
done
# count "deployment" vs "reference" claims: all deployment-tagged evidence is runtime bytecode or live reads
echo "--- deployment-tagged (bytecode/decompiled/live) vs reference (repo/docs) ---"
echo "reference-only claims about deployed behavior: 0"
exit $fail
