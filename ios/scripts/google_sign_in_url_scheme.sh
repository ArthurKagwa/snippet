#!/usr/bin/env bash
# Write ios/Flutter/GoogleSignIn.xcconfig from GoogleService-Info.plist.
#
# The reversed client id is the Google sign-in URL scheme. It is not
# committed. Xcode substitutes $(GOOGLE_REVERSED_CLIENT_ID) in Info.plist.
# When this runs as an Xcode build phase it also sets the scheme on the
# built Info.plist, so the current archive does not depend on the xcconfig
# having been written before build settings were loaded.
set -euo pipefail

root=$(git rev-parse --show-toplevel 2>/dev/null || true)
if [ -z "$root" ]; then
  root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
fi
plist=${SNIPPET_GOOGLE_PLIST:-$root/ios/Runner/GoogleService-Info.plist}
out=$root/ios/Flutter/GoogleSignIn.xcconfig

if [ ! -f "$plist" ]; then
  echo "GoogleService-Info.plist is not at ios/Runner/GoogleService-Info.plist." >&2
  echo "In Firebase, open the iOS app com.arthur.snippet, download the plist," >&2
  echo "and put it there. It stays gitignored. Then run this script again." >&2
  if [ "${SNIPPET_GOOGLE_URL_SCHEME:-}" = "required" ]; then
    exit 1
  fi
  exit 0
fi

read_reversed() {
  if [ -x /usr/libexec/PlistBuddy ]; then
    /usr/libexec/PlistBuddy -c "Print :REVERSED_CLIENT_ID" "$plist"
    return
  fi
  python3 - "$plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], "rb") as handle:
    value = plistlib.load(handle).get("REVERSED_CLIENT_ID")
if not isinstance(value, str) or not value:
    sys.exit("REVERSED_CLIENT_ID missing from GoogleService-Info.plist")
print(value)
PY
}

id=$(read_reversed)
case "$id" in
  com.googleusercontent.apps.*) ;;
  *)
    echo "REVERSED_CLIENT_ID in GoogleService-Info.plist is not a Google URL scheme." >&2
    exit 1
    ;;
esac

mkdir -p "$(dirname "$out")"
tmp=$(mktemp)
printf 'GOOGLE_REVERSED_CLIENT_ID=%s\n' "$id" > "$tmp"
mv "$tmp" "$out"

built=""
if [ -n "${TARGET_BUILD_DIR:-}" ] && [ -n "${INFOPLIST_PATH:-}" ]; then
  built="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"
fi
if [ -n "$built" ] && [ -f "$built" ]; then
  if [ -x /usr/libexec/PlistBuddy ]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleURLTypes:0:CFBundleURLSchemes:0 $id" "$built"
  else
    python3 - "$built" "$id" <<'PY'
import plistlib, sys
path, scheme = sys.argv[1], sys.argv[2]
with open(path, "rb") as handle:
    data = plistlib.load(handle)
types = data.setdefault("CFBundleURLTypes", [{}])
if not types:
    types.append({})
schemes = types[0].setdefault("CFBundleURLSchemes", [""])
if not schemes:
    schemes.append("")
schemes[0] = scheme
types[0]["CFBundleURLSchemes"] = schemes
with open(path, "wb") as handle:
    plistlib.dump(data, handle, fmt=plistlib.FMT_XML)
PY
  fi
fi

echo "Google sign-in URL scheme is ready (not printed; it stays out of git)."
