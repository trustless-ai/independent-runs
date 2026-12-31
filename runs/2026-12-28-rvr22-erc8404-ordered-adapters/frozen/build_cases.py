#!/usr/bin/env python3
"""Echo's independent derivation for RVR #22 at 1efb7b4 (ERC-8404 @ 1325d22d, procedure L402-L468).
Builds verify inputs from examples/alpha.json and records the PREDICTED first terminal decision for each,
derived from the ERC text, the profile package and the report contract only -- before reading the adapters,
the tests or any *.expected.json. Writes cases/<name>.json and predictions.json.
Prediction tuple: step, tag (arm), reason, evaluationPerformed, rawOriginal, originalChecks, verificationOutcome."""
import base64, copy, hashlib, json, os, sys

repo = sys.argv[1]; out = sys.argv[2]
alpha = json.load(open(os.path.join(repo, "conformance/erc8404-1325d22d/examples/alpha.json")))
canon = lambda o: json.dumps(o, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()
sha = lambda b: hashlib.sha256(b).hexdigest()
b64 = lambda b: base64.b64encode(b).decode()
ORIG = base64.b64decode(alpha["originalBase64"])
ZERO = "0" * 64

def c(): return copy.deepcopy(alpha)
def no_orig(x): x.pop("originalBase64", None); return x
def no_payload(x): x["candidate"]["payloadsBase64"] = {}; return x

cases, pred = {}, {}
def add(name, inp, step, tag, reason, ev, raw, chk, outcome=None, note=""):
    cases[name] = inp
    pred[name] = {"step": step, "tag": tag, "reason": reason, "evaluationPerformed": ev,
                  "rawOriginal": raw, "originalChecks": chk, "verificationOutcome": outcome, "note": note}

G, C, R, D = "GATE_REJECTED", "CANNOT_RECOMPUTE", "REPRODUCED", "DIVERGED"
NP, IP, IR = "NOT_PERFORMED", "INGRESS_PASSED", "INGRESS_REJECTED"
NR, SV, MW, NM, F = "NOT_REACHED", "SUPPLIED_VALIDATED", "MATCHING_WITNESS_VALIDATED", "NO_MATCHING_WITNESS", "FAILED"

# baseline
add("E00_alpha", c(), "10", R, "IDENTICAL", True, IP, SV, "VERIFIED")
x = no_orig(c()); add("E01_alpha_no_original", x, "10", R, "IDENTICAL", True, NP, MW, "VERIFIED", "step 9 equality -> witness, then step 10")

# step 1 beats everything later
x = no_payload(c()); x["receipt"]["extra"] = "x"
add("E02_extra_member_and_missing_payload", x, "1", G, "RECEIPT_SHAPE", False, NP, NR)
x = c(); x["receipt"]["outcome"] = "MAYBE"; x["receipt"]["verificationProfileDigest"] = ZERO
add("E03_bad_outcome_enum_and_profile_digest", x, "1", G, "RECEIPT_SHAPE", False, NP, NR)
x = no_payload(c()); x["receipt"]["reasonCode"] = 5
add("E04_reason_not_string_and_missing_payload", x, "1", G, "RECEIPT_SHAPE", False, NP, NR)
x = no_payload(c()); x["receipt"]["resultDigest"] = x["receipt"]["resultDigest"].upper()
add("E05_uppercase_digest_and_missing_payload", x, "1", G, "RECEIPT_SHAPE", False, NP, NR)
x = c(); del x["receipt"]; x["receiptBase64"] = b64(b"{not json")
add("E06_receipt_bytes_malformed", x, "1", G, "RECEIPT_SHAPE", False, NP, NR)

# namespace membership is a 4c check, not step 1
x = no_payload(c()); x["receipt"]["reasonCode"] = "rvr.v0.not_a_code"
add("E07_unknown_reason_and_missing_payload", x, "3", C, "PRESENT_PAYLOAD_UNAVAILABLE", False, NP, NR, None, "namespace only at 4c")
x = c(); x["receipt"]["reasonCode"] = "rvr.v0.not_a_code"
add("E08_unknown_reason_only", x, "4c", G, "UNKNOWN_REASON", False, NP, NR)
x = no_orig(c()); x["receipt"]["reasonCode"] = "rvr.v0.not_a_code"
add("E09_unknown_reason_no_original", x, "4c", G, "UNKNOWN_REASON", False, NP, NR, None, "4c before step 9")

# step 2
x = no_payload(c()); x["receipt"]["verificationProfileDigest"] = ZERO
add("E10_profile_digest_and_missing_payload", x, "2", G, "SELECTED_PROFILE_DIGEST_MISMATCH", False, NP, NR)
x = c(); x["receipt"]["verificationProfileDigest"] = ZERO; x["receipt"]["reasonCode"] = "rvr.v0.not_a_code"
add("E11_profile_digest_and_unknown_reason", x, "2", G, "SELECTED_PROFILE_DIGEST_MISMATCH", False, NP, NR)

# step 3 beats 4d
x = no_payload(c()); x["originalBase64"] = b64(b"{")
add("E12_missing_payload_and_malformed_original", x, "3", C, "PRESENT_PAYLOAD_UNAVAILABLE", False, NP, NR)
x = no_payload(no_orig(c())); x["receipt"]["resultDigest"] = ZERO
add("E13_missing_payload_and_diverged_digest", x, "3", C, "PRESENT_PAYLOAD_UNAVAILABLE", False, NP, NR)

# deferral of the whole descriptor sequence
x = no_payload(c()); del x["candidate"]["evidenceSet"]["members"][0]["status"]
add("E14_no_status_and_missing_payload", x, "5", G, "CLOSURE_INVALID", False, IP, SV, None, "sequence deferred, 4d passes, closure fails")
x = no_payload(c()); x["candidate"]["evidenceSet"]["members"][0]["id"] = ""
add("E15_empty_id_and_missing_payload", x, "5", G, "CLOSURE_INVALID", False, IP, SV)
x = no_payload(c()); x["candidate"]["evidenceSet"]["members"].append({"id": "other", "status": "MAYBE"})
add("E16_one_unusable_status_defers_all", x, "5", G, "CLOSURE_INVALID", False, IP, SV, None, "PRESENT subject has no payload but the whole sequence is deferred")
x = no_payload(c()); x["candidate"]["evidenceSet"]["members"].append({"id": "other", "status": "PRESENT", "mediaType": "x", "byteLength": "1"})
x["candidate"]["payloadsBase64"] = {"other": b64(b"o")}
add("E17_missing_digest_does_not_defer", x, "3", C, "PRESENT_PAYLOAD_UNAVAILABLE", False, NP, NR, None, "usable status+id, so availability is checked: subject missing")

# step 4d with supplied original
x = c(); x["receipt"]["reasonCode"] = "rvr.v0.digest_mismatch"
add("E18_supplied_original_projection_mismatch", x, "4d", G, "ORIGINAL_PROJECTION_MISMATCH", False, IP, F)
x = c(); x["originalBase64"] = b64(b"{")
add("E19_original_malformed", x, "4d", G, "ORIGINAL_INGRESS_INVALID", False, IR, F)
x = c(); x["originalBase64"] = ""
add("E20_original_empty_bytes", x, "4d", G, "ORIGINAL_INGRESS_INVALID", False, IR, F, None, "empty is present, not absent")
x = c(); x["originalBase64"] = b64(b"null")
add("E21_original_null", x, "4d", G, "ORIGINAL_RESULT_INVALID", False, IP, F, None, "ALT: ORIGINAL_INGRESS_INVALID if ingress demands an object")
x = c(); x["originalBase64"] = b64(json.dumps(json.loads(ORIG), indent=1).encode())
add("E22_original_noncanonical_whitespace", x, "4d", G, "RAW_ORIGINAL_MISMATCH", False, IP, F, None, "ALT: ORIGINAL_INGRESS_INVALID if strict canonical parse is the ingress")
x = c(); x["receipt"]["resultDigest"] = ZERO
add("E23_supplied_original_digest_mismatch", x, "4d", G, "ORIGINAL_RESULT_DIGEST_MISMATCH", False, IP, F)
x = c(); x["deliveryBase64"] = b64(b"garbage")
add("E24_unsolicited_delivery", x, "10", R, "IDENTICAL", True, IP, SV, "VERIFIED", "no authenticated obligation")

# step 5
x = c(); x["candidate"]["payloadsBase64"] = {"subject": b64(b"alphb")}
add("E25_payload_bytes_differ_from_descriptor", x, "5", G, "CLOSURE_INVALID", False, IP, SV)
x = c(); del x["candidate"]["payloadsBase64"]; x["candidate"]["payloads"] = [{"id": "subject", "base64": "YWxwaGE="}] * 2
add("E26_duplicate_payload_entries", x, "5", G, "CLOSURE_INVALID", False, IP, SV, None, "availability satisfied; multiplicity at 5")
x = c(); x["candidate"]["evidenceSet"]["members"][0] = {"id": "subject", "status": "UNAVAILABLE", "reasonCode": "rvr.v0.evidence_unavailable"}
add("E27_payload_for_unavailable_member", x, "5", G, "CLOSURE_INVALID", False, IP, SV)

# step 9 (original absent)
x = no_orig(c()); x["receipt"]["reasonCode"] = "rvr.v0.digest_mismatch"
add("E28_witness_projection_mismatch", x, "9", G, "ORIGINAL_PROJECTION_MISMATCH", True, NP, F)
x = no_orig(c()); x["receipt"]["resultDigest"] = ZERO
add("E29_no_original_digest_diverged", x, "9", D, "RESULT_DIGEST_DIVERGED_ORIGINAL_UNVALIDATED", True, NP, NM, "VERIFIED")
x = no_orig(c()); x["receipt"]["resultDigest"] = ZERO; x["receipt"]["outcome"] = "REFUTED"
add("E30_diverged_digest_masks_projection", x, "9", D, "RESULT_DIGEST_DIVERGED_ORIGINAL_UNVALIDATED", True, NP, NM, "VERIFIED", "mismatch arm leaves projections unvalidated")
x = no_orig(c()); x["candidate"]["evidenceSet"]["members"][0] = {"id": "subject", "status": "UNAVAILABLE", "reasonCode": "rvr.v0.evidence_unavailable"}; x["candidate"]["payloadsBase64"] = {}
add("E31_unavailable_member_no_original", x, "9", D, "RESULT_DIGEST_DIVERGED_ORIGINAL_UNVALIDATED", True, NP, NM, "UNVERIFIABLE")
x = no_orig(c()); x["candidate"]["evidenceSet"]["members"][0]["mediaType"] = "text/plain"
add("E32_identity_only_divergence_no_original", x, "10", D, "IDENTITY_DIVERGED", True, NP, MW, "VERIFIED", "result digest matches -> witness; evidenceSet digest differs")

# step 10 with supplied original
x = c(); x["candidate"]["evidenceSet"]["members"][0] = {"id": "subject", "status": "UNAVAILABLE", "reasonCode": "rvr.v0.evidence_unavailable"}; x["candidate"]["payloadsBase64"] = {}
add("E33_unavailable_member_supplied_original", x, "10", D, "IDENTITY_DIVERGED", True, IP, SV, "UNVERIFIABLE")
newp = b"alphb"; x = c(); m = x["candidate"]["evidenceSet"]["members"][0]; m["digest"] = sha(newp)
x["candidate"]["payloadsBase64"] = {"subject": b64(newp)}
add("E34_consistent_new_payload_refuted", x, "10", D, "IDENTITY_DIVERGED", True, IP, SV, "REFUTED")
r = json.loads(ORIG); r["outcome"] = "REFUTED"; r["reasonCode"] = "rvr.v0.digest_mismatch"; r["evaluation"]["observedDigest"] = ZERO
ob = canon(r); x = c(); x["originalBase64"] = b64(ob); x["receipt"].update(resultDigest=sha(ob), outcome="REFUTED", reasonCode="rvr.v0.digest_mismatch")
add("E35_receipt_and_original_agree_on_refuted", x, "4d", G, "ORIGINAL_RESULT_INVALID", False, IP, F, None,
    "the original is schema-valid but violates the profile rule outcome/reason must follow observed vs expected digests; ALT: step 10 DIVERGED VERIFIED if 4d checks only shape")

os.makedirs(os.path.join(out, "cases"), exist_ok=True)
for n, v in cases.items(): open(os.path.join(out, "cases", n + ".json"), "w").write(json.dumps(v, indent=1))
open(os.path.join(out, "predictions.json"), "w").write(json.dumps(pred, indent=1, sort_keys=True))
print(len(cases), "cases")
