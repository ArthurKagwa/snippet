#!/usr/bin/env bash
# Build a Snippet iOS IPA and upload it to TestFlight. Run from anywhere
# inside the repo. macOS with Xcode. There is no CI release.
#
#   release-ios.sh [--dry-run] [--skip-build] [--skip-tests] [--allow-dirty]
#
# --dry-run builds the IPA and validates it with altool. It does not upload,
# so nothing reaches TestFlight. The one-time setup is docs/ios-release.md.
set -euo pipefail

dry_run=false skip_build=false skip_tests=false allow_dirty=false
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=true ;;
    --skip-build) skip_build=true ;;
    --skip-tests) skip_tests=true ;;
    --allow-dirty) allow_dirty=true ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

root=$(git rev-parse --show-toplevel)
cd "$root"
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
export FASTLANE_SKIP_UPDATE_CHECK=1 FASTLANE_OPT_OUT_USAGE=1 FASTLANE_HIDE_CHANGELOG=1
export SNIPPET_GOOGLE_URL_SCHEME=required

key_id=${SNIPPET_ASC_KEY_ID:-${APP_STORE_CONNECT_API_KEY_KEY_ID:-}}
issuer=${SNIPPET_ASC_ISSUER_ID:-${APP_STORE_CONNECT_API_KEY_ISSUER_ID:-}}
key=${SNIPPET_ASC_KEY_PATH:-${APP_STORE_CONNECT_API_KEY_KEY_FILEPATH:-$HOME/.config/snippet/AuthKey.p8}}
[ -n "$key_id" ] || { echo "Set SNIPPET_ASC_KEY_ID" >&2; exit 1; }
[ -n "$issuer" ] || { echo "Set SNIPPET_ASC_ISSUER_ID" >&2; exit 1; }
[ -f "$key" ] || { echo "No App Store Connect API key at $key" >&2; exit 1; }
command -v fastlane >/dev/null || { echo "fastlane missing: brew install fastlane" >&2; exit 1; }
command -v flutter >/dev/null || { echo "flutter missing" >&2; exit 1; }

version=$(sed -n 's/^version: *//p' pubspec.yaml)
echo "==> Snippet $version -> TestFlight$($dry_run && echo ', dry run')"

if command -v python3 >/dev/null; then
  echo "==> iOS plists"
  python3 ios/scripts/check_ios_plists.py
elif [ -x /usr/libexec/PlistBuddy ]; then
  /usr/libexec/PlistBuddy -c "Print :CFBundleDisplayName" ios/Runner/Info.plist >/dev/null
  /usr/libexec/PlistBuddy -c "Print :NSPrivacyTracking" ios/Runner/PrivacyInfo.xcprivacy >/dev/null
else
  echo "Need python3 or PlistBuddy to check the iOS plists." >&2
  exit 1
fi

# Whatever is in the working tree ships, so refuse uncommitted app code.
dirty=$(git status --porcelain -- lib pubspec.yaml pubspec.lock android/app ios assets/fonts)
if [ -n "$dirty" ] && ! $allow_dirty; then
  echo "Uncommitted app changes would ship in this build:" >&2
  echo "$dirty" >&2
  echo "Commit them, or pass --allow-dirty." >&2
  exit 1
fi

$skip_tests || { echo "==> flutter test"; flutter test; }

echo "==> fastlane release"
cd ios
fastlane release skip_build:"$skip_build" dry_run:"$dry_run"
