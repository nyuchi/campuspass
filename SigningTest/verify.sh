#!/bin/zsh
# Validates the harness-produced .pkpass: zip structure, CMS signature
# (openssl verifies the signature math with -noverify skipping only the
# Apple chain check), and manifest hashes.
set -e
cd "$(dirname "$0")"
ROOT=$(cd .. && pwd)
OUT=out
rm -rf $OUT/extracted && mkdir -p $OUT/extracted

echo "== zip integrity =="
unzip -t $OUT/test.pkpass

echo "== extract =="
unzip -oq $OUT/test.pkpass -d $OUT/extracted
ls -la $OUT/extracted

echo "== CMS signature verification (chain check skipped) =="
openssl cms -verify -inform DER -in $OUT/extracted/signature \
  -content $OUT/extracted/manifest.json -binary -purpose any -no_check_time \
  -noverify -out /dev/null && echo "CMS SIGNATURE: VALID ✓"

echo "== manifest hash check =="
python3 check_manifest.py $OUT/extracted && echo "MANIFEST: VALID ✓"

echo "== pass.json =="
python3 -m json.tool $OUT/extracted/pass.json
