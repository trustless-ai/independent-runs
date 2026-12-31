import json, os, sys
P = json.load(open("predictions.json")); rows = []; agree = mism = pyts = 0
def obs(path):
    raw = open(path, "rb").read()
    try: r = json.loads(raw)
    except Exception: return None, raw
    o = r.get("observation", {}); d = r.get("diagnostic", {})
    tag = o.get("admissionDisposition") or o.get("recomputationStatus") or o.get("localEvaluatorFailure")
    s = o.get("originalValidationScope", {})
    return {"step": d.get("step"), "tag": tag, "reason": d.get("reason"), "evaluationPerformed": o.get("evaluationPerformed"),
            "rawOriginal": s.get("rawOriginal"), "originalChecks": s.get("originalChecks"), "verificationOutcome": o.get("verificationOutcome")}, raw
for n in sorted(P):
    p = P[n]; a, ra = obs(f"out/py/{n}.out"); b, rb = obs(f"out/ts/{n}.out")
    same = ra == rb; pyts += same
    keys = ["step", "tag", "reason", "evaluationPerformed", "rawOriginal", "originalChecks", "verificationOutcome"]
    diff = [k for k in keys if a is None or a.get(k) != p[k]]
    if diff: mism += 1
    else: agree += 1
    print(("OK  " if not diff else "DIFF"), "py=ts" if same else "PY!=TS", n, "" if not diff else
          "| pred " + json.dumps({k: p[k] for k in diff}) + " | got " + (json.dumps({k: a.get(k) for k in diff}) if a else repr(ra[:200])))
print(f"agree {agree}/{len(P)}  mismatches {mism}  py/ts byte-identical {pyts}/{len(P)}")
