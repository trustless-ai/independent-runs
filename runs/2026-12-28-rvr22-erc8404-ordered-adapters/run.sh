#!/bin/bash
# runs inside the container: /w/repo (RVR @1efb7b4), /w/derive (cases)
set -u
cd /w/repo/conformance/erc8404-1325d22d
python3 --version; bun --version
echo "== baseline"; python3 -I -B -S check.py --legacy --reference /w/derive/erc-8404.md > /w/derive/out/baseline.txt; echo "exit $?"; sha256sum /w/derive/out/baseline.txt; tail -5 /w/derive/out/baseline.txt
echo "== smoke"; python3 -I -B -S adapter.py --check | tail -2; bun adapter.ts --check | tail -2
echo "== repo suite"; (cd /w/repo && python3 -m unittest discover -s tests -p "test_*.py" 2>&1 | tail -3)
mkdir -p /w/derive/out/py /w/derive/out/ts
for f in /w/derive/cases/*.json; do n=$(basename $f .json)
  python3 -I -B -S adapter.py --verify $f --package package > /w/derive/out/py/$n.out 2>/w/derive/out/py/$n.err; echo $? > /w/derive/out/py/$n.rc
  bun adapter.ts --verify $f --package package > /w/derive/out/ts/$n.out 2>/w/derive/out/ts/$n.err; echo $? > /w/derive/out/ts/$n.rc
done; echo "cases done"
