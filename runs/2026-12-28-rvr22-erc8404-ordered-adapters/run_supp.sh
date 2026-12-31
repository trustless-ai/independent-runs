#!/bin/bash
# supplementary cases (not blind), inside the container
cd /w/repo/conformance/erc8404-1325d22d; O=/w/derive/supp-out; mkdir -p $O
for f in /w/derive/supp/S[1-8]*.json; do n=$(basename $f .json)
  python3 -I -B -S adapter.py --verify $f --package package > $O/$n.py.out; echo $? > $O/$n.py.rc
  bun adapter.ts --verify $f --package package > $O/$n.ts.out; echo $? > $O/$n.ts.rc
done
c=/w/derive/supp/S9_astral_ids.candidate.json
python3 -I -B -S adapter.py --package package --issue $c > $O/S9.issue.py.out
bun adapter.ts --package package --issue $c > $O/S9.issue.ts.out
bun adapter.ts --verify $O/S9.issue.py.out --package package > $O/S9.verify-py-issue.ts.out
python3 -I -B -S adapter.py --verify $O/S9.issue.ts.out --package package > $O/S9.verify-ts-issue.py.out
echo done
