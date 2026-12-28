#!/bin/bash
# madenci-midi'yi Apple clang ile derler, Intel'de sınar, install-mac.sh'e gömer -> dist/install-mac.sh
set -eo pipefail
cd "$(dirname "$0")"; mkdir -p ../dist
for a in x86_64 arm64; do clang -Os -arch $a -mmacosx-version-min=11.0 madenci-midi.c -o ../dist/h_$a; strip ../dist/h_$a; codesign --force -s - ../dist/h_$a; done

# Gerçek test: bu makinenin mimarisindeki yardımcıyı çalıştır
H=../dist/h_$(uname -m)
"$H" & P=$!
trap 'kill $P 2>/dev/null || true' EXIT
sleep 3
"$H" --list
"$H" --test
echo "YARDIMCI TESTİ TAMAM ($(uname -m))"

python3 - <<'PY'
import base64, gzip, re, textwrap
s = open('install-mac.sh', encoding='utf-8').read()
for a in ('x86_64', 'arm64'):
    blob = '\n'.join(textwrap.wrap(base64.b64encode(gzip.compress(open('../dist/h_' + a, 'rb').read())).decode(), 76))
    s, n = re.subn(r"(emit_%s\(\) \{ cat <<'B64'\n).*?(\nB64\n)" % a, lambda m: m[1] + blob + m[2], s, flags=re.S)
    assert n == 1
open('../dist/install-mac.sh', 'w', encoding='utf-8', newline='\n').write(s)
PY
bash -n ../dist/install-mac.sh
