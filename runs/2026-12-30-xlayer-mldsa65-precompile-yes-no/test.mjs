// ML-DSA-65 yes/no control against X Layer mainnet precompile 0x786c...0100 (read-only eth_call)
import { ml_dsa65 } from '@noble/post-quantum/ml-dsa.js';
import { randomBytes } from 'node:crypto';
const RPC = 'https://rpc.xlayer.tech', PRE = '0x786c617965720000000000000000000000000100';
const hex = b => Buffer.from(b).toString('hex');
async function call(data) {
  const r = await fetch(RPC, {method:'POST', headers:{'content-type':'application/json'},
    body: JSON.stringify({jsonrpc:'2.0', id:1, method:'eth_call', params:[{to:PRE, data:'0x'+data, gas:'0x200000'}, 'latest']})});
  const j = await r.json(); return j.result ?? ('ERR ' + JSON.stringify(j.error));
}
const block = await (await fetch(RPC,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({jsonrpc:'2.0',id:1,method:'eth_blockNumber',params:[]})})).json();
const { publicKey: pk, secretKey: sk } = ml_dsa65.keygen(randomBytes(32));
const msg = new TextEncoder().encode('trustless-ai WG control 2026-12-30: ML-DSA-65 on X Layer mainnet');
let sig; try { sig = ml_dsa65.sign(msg, sk); if (!ml_dsa65.verify(sig, msg, pk)) throw 0; }
catch { sig = ml_dsa65.sign(sk, msg); }  // older noble arg order
const localOk = (() => { try { return ml_dsa65.verify(sig, msg, pk); } catch { return ml_dsa65.verify(pk, msg, sig); } })();
console.log('block', parseInt(block.result,16), 'pk', pk.length, 'sig', sig.length, 'local verify', localOk);
const flip = (a, i) => { const c = Uint8Array.from(a); c[i] ^= 1; return c; };
const cases = [
  ['VALID (pk||sig||msg)', hex(pk)+hex(sig)+hex(msg)],
  ['sig byte 100 flipped', hex(pk)+hex(flip(sig,100))+hex(msg)],
  ['msg byte 0 flipped', hex(pk)+hex(sig)+hex(flip(msg,0))],
  ['pk byte 50 flipped', hex(flip(pk,50))+hex(sig)+hex(msg)],
  ['other key', hex(ml_dsa65.keygen(randomBytes(32)).publicKey)+hex(sig)+hex(msg)],
  ['VALID again', hex(pk)+hex(sig)+hex(msg)],
];
for (const [n, d] of cases) console.log(n.padEnd(24), await call(d));
