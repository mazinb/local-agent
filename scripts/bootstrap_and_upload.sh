#!/usr/bin/env bash
# Build + upload LocalAgent (com.getzoro.localagent) to App Store Connect / TestFlight.
# Signed end-to-end automatically (-allowProvisioningUpdates) like the proven
# health-ops pipeline; distribution identity: iPhone Distribution: mazin Biviji (Y4KNF8GPPR).
# Auth for upload: ~/.asc/config.json (issuer_id + key_id + private_key_path)
# or ASC_API_KEY_ID / ASC_API_ISSUER (+ AuthKey_<id>.p8).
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
if [[ -z "${ASC_API_ISSUER}" && -f "$HOME/.asc/config.json" ]]; then
  ASC_API_ISSUER="$(python3 -c 'import json,pathlib; print(json.loads(pathlib.Path.home().joinpath(".asc/config.json").read_text()).get("issuer_id") or "")' 2>/dev/null || true)"
fi
if [[ -z "${ASC_API_ISSUER}" ]]; then
  echo "ASC API issuer unavailable — build only, no upload."; exit 1
fi

ARCHIVE="$ROOT/build/LocalAgent.xcarchive"
EXPORT="$ROOT/build/export"
rm -rf "$ARCHIVE" "$EXPORT"
mkdir -p "$ROOT/build"

xcodebuild \
  -project LocalAgent.xcodeproj \
  -scheme LocalAgent \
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
  -exportPath "$EXPORT" \
  -allowProvisioningUpdates

IPA="$(ls -1t "$EXPORT"/*.ipa | head -n1)"
echo "IPA: $IPA"

echo "Uploading to App Store Connect via API key ${ASC_API_KEY_ID}…"
xcrun altool --upload-app --type ios -f "$IPA" \
  --apiKey "${ASC_API_KEY_ID}" \
  --apiIssuer "${ASC_API_ISSUER}"
echo "Upload finished. Register 'Local Agent' in App Store Connect, then TestFlight."