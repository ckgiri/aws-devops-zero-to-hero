#!/usr/bin/env bash
# Shows direct KMS encryption (small data) and envelope encryption with a data key.
set -euo pipefail
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

echo "== Direct encrypt and decrypt (up to 4 KB)"
echo "card ending 4242" > note.txt
aws kms encrypt --key-id alias/aws30-app --plaintext fileb://note.txt \
  --query CiphertextBlob --output text | base64 -d > note.enc
aws kms decrypt --ciphertext-blob fileb://note.enc --query Plaintext --output text | base64 -d

echo "== Envelope encryption for large data"
aws kms generate-data-key --key-id alias/aws30-app --key-spec AES_256 > key.json
python3 -c "import json,base64;d=json.load(open('key.json'));open('plain.key','wb').write(base64.b64decode(d['Plaintext']));open('enc.key','wb').write(base64.b64decode(d['CiphertextBlob']))"
head -c 5000000 /dev/urandom > big.bin
openssl enc -aes-256-cbc -pbkdf2 -in big.bin -out big.bin.enc -pass file:plain.key
rm plain.key key.json
echo "Encrypted 5 MB locally. Only enc.key (the wrapped data key) is stored next to the data."

aws kms decrypt --ciphertext-blob fileb://enc.key --query Plaintext --output text | base64 -d > plain.key
openssl enc -d -aes-256-cbc -pbkdf2 -in big.bin.enc -out big.out -pass file:plain.key
cmp big.bin big.out && echo "Round trip OK"
