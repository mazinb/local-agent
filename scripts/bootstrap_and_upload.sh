#!/usr/bin/env bash
# Build + upload LocalAgent (com.getzoro.localagent) to App Store Connect / TestFlight.
# Manual Release signing end-to-end (proven health pipeline; automatic + ASC-key
# path is a dead end headless — no dev profile matches the API-created cert):
#   - identity: "iPhone Distribution: mazin Biviji (Y4KNF8GPPR)" <-> profile
#     "Local Agent AppStore CI" in ~/Library/MobileDevice/Provisioning Profiles/
#   - belt: mints that profile via ASC API first if missing (scripts/mint_asc_assets.py)
# Auth for upload: ~/.asc/config.json (issuer_id + key_id + private_key_path).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodegen >/dev/null; then
  if command -v brew >/dev/null; then brew install xcodegen
  else echo "Install XcodeGen: brew install xcodegen"; exit 1; fi
fi

xcodegen generate

IDENTITY="iPhone Distribution: mazin Biviji (Y4KNF8GPPR)"
PROFILE_NAME="Local Agent AppStore CI"

if ! security find-identity -v -p codesigning "$HOME/Library/Keychains/login.keychain-db" 2>/dev/null \
  | grep -q "iPhone Distribution: mazin Biviji"; then
  echo "Distribution identity not in login keychain."; exit 1
fi

ASC_API_KEY_ID="${ASC_API_KEY_ID:-${ASC_KEY_ID:-327KML23R2}}"
ASC_API_ISSUER="${ASC_API_ISSUER:-${ASC_ISSUER_ID:-}}"
if [[ -z "${ASC_API_ISSUER}" && -f "$HOME/.asc/config.json" ]]; then
  ASC_API_ISSUER="$(python3 -c 'import json,pathlib; print(json.loads(pathlib.Path.home().joinpath(".asc/config.json").read_text()).get("issuer_id") or "")' 2>/dev/null || true)"
fi

# The icon now lives in the asset catalog (Info.plist CFBundleIconName=read from it);
# app-store validation requires the AppStore profile to include the distribution cert.
PROFILE_INSTALLED=0
for f in "$HOME/Library/MobileDevice/Provisioning Profiles"/*.provisionprofile; do
  [[ -e "$f" ]] || continue
  if security cms -D -i "$f" 2>/dev/null | grep -q "com.getzoro.localagent"; then
    PROFILE_INSTALLED=1; break
  fi
done
if [[ "$PROFILE_INSTALLED" -eq 0 ]]; then
  echo "Profile '$PROFILE_NAME' (com.getzoro.localagent) not found — minting via ASC API…"
  python3 "$ROOT/scripts/mint_asc_assets.py" || true
fi

ARCHIVE="$ROOT/build/LocalAgent.xcarchive"
EXPORT="$ROOT/build/export"
rm -rf "$ARCHIVE" "$EXPORT"
mkdir -p "$ROOT/build"

EXTRA=()
if [[ -n "${ASC_API_ISSUER}" ]]; then
  EXTRA+=(-allowProvisioningUpdates -authenticationKeyPath "$(python3 -c 'import json,pathlib; print(pathlib.Path.home().joinpath(json.loads(pathlib.Path.home().joinpath(".asc/config.json").read_text()).get("private_key_path") or ".asc/AuthKey").expanduser())' 2>/dev/null || true)")
fi

xcodebuild \
  -project LocalAgent.xcodeproj \
  -scheme LocalAgent \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  CODE_SIGN_STYLE=Manual \
  PROVISIONING_PROFILE_SPECIFIER="${PROFILE_NAME}" \
  CODE_SIGN_IDENTITY="${IDENTITY}" \
  archive

cat >"$ROOT/build/ExportOptions-local.plist" <<'PLIST'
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
	<string>manual</string>
</dict>
</plist>
PLIST

xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$ROOT/build/ExportOptions-local.plist" \
  -exportPath "$EXPORT"

IPA="$(ls -1t "$EXPORT"/*.ipa | head -n1)"
echo "IPA: $IPA"

if [[ -z "${ASC_API_ISSUER}" ]]; then
  echo "ASC issuer unavailable — archive+export done, skipping upload."; exit 0
fi
echo "Uploading to App Store Connect via API key ${ASC_API_KEY_ID}…"
xcrun altool --upload-app --type ios -f "$IPA" \
  --apiKey "${ASC_API_KEY_ID}" \
  --apiIssuer "${ASC_API_ISSUER}"
echo "Upload finished. Register 'Local Agent' in App Store Connect, then TestFlight."