# Supplementary S8 and S9 (not blind; written after reading close() and the TS sort). Args: <RVR repo> <out dir>
import base64, copy, hashlib, json, os, sys
d = os.path.join(sys.argv[1], "conformance/erc8404-1325d22d/examples"); out = os.path.join(sys.argv[2], "supp"); os.makedirs(out, exist_ok=True)
a = json.load(open(os.path.join(d, "alpha.json")))
x = copy.deepcopy(a); x["candidate"]["claim"]["evidenceMember"] = "ghost"; x.pop("originalBase64")
json.dump(x, open(os.path.join(out, "S8_claim_names_absent_member.json"), "w"))
c = json.load(open(os.path.join(d, "alpha.candidate.json")))
ids = ["～", "\U0001F600", "a"]; mem = []; pl = {}
for i in ids:
    b = i.encode(); mem.append({"id": i, "status": "PRESENT", "mediaType": "x", "byteLength": str(len(b)), "digest": hashlib.sha256(b).hexdigest()}); pl[i] = base64.b64encode(b).decode()
c["evidenceSet"]["members"] = mem; c["payloadsBase64"] = pl; c["claim"]["evidenceMember"] = "\U0001F600"; c["claim"]["expectedDigest"] = hashlib.sha256("\U0001F600".encode()).hexdigest()
json.dump(c, open(os.path.join(out, "S9_astral_ids.candidate.json"), "w"), ensure_ascii=False)
