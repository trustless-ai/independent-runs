set -e
cd /w && npm init -y >/dev/null && npm i --silent @noble/post-quantum@0.5 >/dev/null
npm ls @noble/post-quantum | tail -2
node test.mjs
