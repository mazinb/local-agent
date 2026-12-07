#!/usr/bin/env bash
# Build + upload HermesMobile (com.getzoro.hermes) to App Store Connect / TestFlight.
# Same MANUAL signing end-to-end pattern as health-ops (proven headless on the Mac mini).
# Auth for upload: ~/.asc/config.json (issuer_id + key_id + private_key_path).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodegen >/dev/null; then
  if command -v brew >/dev/null; then brew install xcodegen
  else echo "Install XcodeGen: brew install xcodegen"; exit 1; fi
fi

xcodegen generate

ASC_API_KEY_ID="${ASC_API_KEY_ID:-${ASC_KEY_ID:-327KML23R2}}"
ASC_API_ISSUER="${ASC_API_ISSUER:-${ASC_ISSUER_ID:-}}"
ASC_KEY_PATH="${ASC_KEY_PATH:-$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_API_KEY_ID}.p8}"
if [[ -z "${ASC_API_ISSUER}" && -f "$HOME/.asc/config.json" ]]; then
  ASC_API_ISSUER="$(python3 -c 'import json,pathlib; print(json.loads(pathlib.Path.home().joinpath(".asc/config.json").read_text()).get("issuer_id") or "")' 2>/dev/null || true)"
fi
if [[ ! -f "${ASC_KEY_PATH}" && -f "$HOME/.asc/config.json" ]]; then
  ASC_KEY_PATH="$(python3 -c 'import json,pathlib; print(json.loads(pathlib.Path.home().joinpath(".asc/config.json").read_text()).get("private_key_path") or "")' 2>/dev/null || true)"
fi
if [[ -z "${ASC_API_ISSUER}" || ! -f "${ASC_KEY_PATH}" ]]; then
  echo "ASC API key unavailable (need ASC_API_ISSUER + ${ASC_KEY_PATH}) — build only, no upload."; exit 1
fi

IDENTITY="iPhone Distribution: mazin Biviji (Y4KNF8GPPR)"

# First run: register the bundle id + provisioning profile in ASC for free,
# then re-run with AUTOMATIC signing so the profile exists on the Mac.
if [[ "${AUTO_SIGN:-0}" = "1" ]]; then
  SIGN_FLAG="-allowProvisioningUpdates"
else
  SIGN_FLAG=""
  if ! security find-identity -v -p codesigning "$HOME/Library/Keychains/login.keychain-db" 2>/dev/null \
    | grep -q "iPhone Distribution: mazin Biviji"; then
    echo "Distribution identity not found in login keychain — run with AUTO_SIGN=1 first."; exit 1
  fi
fi

ARCHIVE="$ROOT/build/HermesMobile.xcarchive"
EXPORT="$ROOT/build/export"
rm -rf "$ARCHIVE" "$EXPORT"
mkdir -p "$ROOT/build"

xcodebuild $SIGN_FLAG \
  -project HermesMobile.xcodeproj \
  -scheme HermesMobile \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  archive

EXPORT_PLIST="$ROOT/build/ExportOptions-local.plist"
cat >"$EXPORT_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>teamID</key>
	<string>Y4KNF8GPPR</string>
	<key>uploadSymbols</key>
	<true/>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>destination</key>
	<string>export</string>
</dict>
</plist>
PLIST

xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -exportPath "$EXPORT"

IPA="$(ls -1t "$EXPORT"/*.ipa | head -n1)"
echo "IPA: $IPA"

echo "Uploading to App Store Connect via API key ${ASC_API_KEY_ID}…"
xcrun altool --upload-app --type ios -f "$IPA" \
  --apiKey "${ASC_API_KEY_ID}" \
  --apiIssuer "${ASC_API_ISSUER}"
echo "Upload finished. Register the HermesMobile app in App Store Connect, then TestFlight."