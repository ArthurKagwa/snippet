#!/usr/bin/env python3
"""Check the iOS plists this repo commits. Exits 0 when they are well formed."""

import plistlib
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "Runner"


def load(name):
    path = root / name
    with path.open("rb") as handle:
        data = plistlib.load(handle)
    if not isinstance(data, dict):
        sys.exit(f"{path} is not a plist dictionary")
    print(f"ok {path}")
    return data


def main():
    info = load("Info.plist")
    privacy = load("PrivacyInfo.xcprivacy")
    entitlements = load("Runner.entitlements")

    if info.get("CFBundleDisplayName") != "Snippet":
        sys.exit("CFBundleDisplayName must be Snippet")
    if info.get("CFBundleShortVersionString") != "$(FLUTTER_BUILD_NAME)":
        sys.exit("version must come from the Flutter build name")
    if info.get("CFBundleVersion") != "$(FLUTTER_BUILD_NUMBER)":
        sys.exit("build number must come from the Flutter build number")
    if info.get("ITSAppUsesNonExemptEncryption") is not False:
        sys.exit("ITSAppUsesNonExemptEncryption must be false")
    photos = info.get("NSPhotoLibraryAddUsageDescription")
    if not isinstance(photos, str) or not photos.strip():
        sys.exit("NSPhotoLibraryAddUsageDescription is missing")

    schemes = []
    for entry in info.get("CFBundleURLTypes") or []:
        schemes.extend(entry.get("CFBundleURLSchemes") or [])
    if any(str(scheme).startswith("com.googleusercontent.apps.") for scheme in schemes):
        sys.exit("Info.plist must not commit a Google reversed client id")
    if "$(GOOGLE_REVERSED_CLIENT_ID)" not in schemes:
        sys.exit("Google sign-in URL scheme must be $(GOOGLE_REVERSED_CLIENT_ID)")

    if privacy.get("NSPrivacyTracking") is not False:
        sys.exit("NSPrivacyTracking must be false")
    reasons = {}
    for entry in privacy.get("NSPrivacyAccessedAPITypes") or []:
        reasons[entry.get("NSPrivacyAccessedAPIType")] = entry.get(
            "NSPrivacyAccessedAPITypeReasons"
        )
    if reasons.get("NSPrivacyAccessedAPICategoryUserDefaults") != ["CA92.1"]:
        sys.exit("UserDefaults reason CA92.1 is missing")
    if reasons.get("NSPrivacyAccessedAPICategoryFileTimestamp") != ["C617.1"]:
        sys.exit("file timestamp reason C617.1 is missing")
    collected = {
        entry.get("NSPrivacyCollectedDataType")
        for entry in privacy.get("NSPrivacyCollectedDataTypes") or []
    }
    for required in (
        "NSPrivacyCollectedDataTypeName",
        "NSPrivacyCollectedDataTypeEmailAddress",
        "NSPrivacyCollectedDataTypeUserID",
        "NSPrivacyCollectedDataTypeOtherUserContent",
    ):
        if required not in collected:
            sys.exit(f"privacy manifest is missing {required}")

    apple = entitlements.get("com.apple.developer.applesignin")
    if apple != ["Default"]:
        sys.exit("Sign in with Apple entitlement must be Default")
    print("iOS plists ok")


if __name__ == "__main__":
    main()
