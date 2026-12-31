# Supplementary cases, written AFTER the first 36 ran and after reading adapter.py's 4d block (so not blind).
import base64, copy, hashlib, json, os, sys
alpha = json.load(open(sys.argv[1])); out = sys.argv[2]
ORIG = base64.b64decode(alpha["originalBase64"]); canon = lambda o: json.dumps(o, sort_keys=True, separators=(",", ":")).encode()
sha = lambda b: hashlib.sha256(b).hexdigest(); b64 = lambda b: base64.b64encode(b).decode()
cases, pred = {}, {}
def add(n, x, step, tag, reason, chk): cases[n] = x; pred[n] = dict(step=step, tag=tag, reason=reason, originalChecks=chk)
r = json.loads(ORIG); r["outcome"] = "REFUTED"; r["reasonCode"] = "rvr.v0.digest_mismatch"   # observed == expected, yet REFUTED
ob = canon(r); x = copy.deepcopy(alpha); x["originalBase64"] = b64(ob); x["receipt"].update(resultDigest=sha(ob), outcome="REFUTED", reasonCode="rvr.v0.digest_mismatch")
add("S1_inconsistent_original_receipt_agrees", x, "4d", "GATE_REJECTED", "ORIGINAL_RESULT_INVALID", "FAILED")
x = copy.deepcopy(alpha); x["originalBase64"] = b64(ORIG[:-1] + b',"schema":"rvr.canonical-result.v0"}')
add("S5_original_duplicate_key", x, "4d", "GATE_REJECTED", "ORIGINAL_INGRESS_INVALID", "FAILED")
x = copy.deepcopy(alpha); r = json.loads(ORIG); r["extra"] = 1; x["originalBase64"] = b64(canon(r))
add("S6_original_number", x, "4d", "GATE_REJECTED", "ORIGINAL_INGRESS_INVALID", "FAILED")
x = copy.deepcopy(alpha); x["originalBase64"] = b64(b"\xef\xbb\xbf" + ORIG)
add("S7_original_bom", x, "4d", "GATE_REJECTED", "ORIGINAL_INGRESS_INVALID", "FAILED")
x = copy.deepcopy(alpha); r = json.loads(ORIG); x["originalBase64"] = b64(json.dumps(r, sort_keys=False, separators=(",", ":")).encode()[::1])
os.makedirs(out + "/supp", exist_ok=True)
for n, v in cases.items(): open(f"{out}/supp/{n}.json", "w").write(json.dumps(v))
open(out + "/supp-predictions.json", "w").write(json.dumps(pred, indent=1, sort_keys=True)); print(len(cases))
