#!/bin/zsh
# Generates a self-signed "Pass Type ID" style certificate + PKCS#12 for testing
# the pass signing engine without an Apple Developer account.
set -e
cd "$(dirname "$0")"
openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem -days 3650 -nodes \
  -subj "/CN=Pass Type ID: pass.com.test.campusid/OU=TESTTEAM123/O=Campus Pass Test/C=US" \
  -addext "basicConstraints=critical,CA:FALSE" \
  -addext "keyUsage=critical,digitalSignature"
openssl pkcs12 -export -out test-identity.p12 -inkey key.pem -in cert.pem -passout pass:test
echo "Created test-identity.p12 (password: test)"
