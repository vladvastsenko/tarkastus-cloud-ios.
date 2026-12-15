#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
base='https://raw.githubusercontent.com/vladvastsenko/tarkastuscloud/701439d0f5aa5752a52809ca105890b2f6aa7b29/app/src/main/res'
curl --fail --silent --show-error --location "$base/mipmap-xxxhdpi/ic_launcher.png" -o "$tmp/icon.png"
curl --fail --silent --show-error --location "$base/drawable-nodpi/tarkastuscloud.png" -o "$tmp/welcome.png"
test "$(git hash-object "$tmp/icon.png")" = '17403db4db66c24562b8772ff906ff65a6ec55d3'
test "$(git hash-object "$tmp/welcome.png")" = '645159625d162450b2afea5bc26c4cb38ca89073'
bash "$root/scripts/import_android_icon.sh" "$tmp/icon.png" "$tmp/welcome.png"
