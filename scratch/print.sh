#!/bin/bash
# Small copies of the pictures, as text in the log.
cd "$1"; mkdir -p small
for f in *.png; do n=${f%.png}; sips -Z 1050 -s format jpeg -s formatOptions 50 "$f" --out "small/$n.jpg" >/dev/null 2>&1; echo "PIC $n"; base64 -i "small/$n.jpg" | fold -w 8000 | sed 's/^/B64 /'; echo; done
