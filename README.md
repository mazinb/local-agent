# Local Agent

Native iOS client for a [Hermes Agent](https://hermes-agent.nousresearch.com) — or any OpenAI-compatible server. Pair by URL in two minutes, chat with the full agent (tools, memory, cron) from your phone.

Local-first: your servers and keys stay on your phone (iOS Keychain). No accounts, no telemetry, no middleman. One app, unlimited endpoints — a Hermes box at home, a friend's agent, or plain OpenAI-compatible APIs.

## Pairing — two minutes

**On the Hermes machine** (one-time setup so the agent exposes an API):

1. Add an API server key:

```bash
echo "API_SERVER_KEY=$(openssl rand -hex 24)" >> ~/.hermes/.env
```

2. Enable the platform (if the gateway keeps an old config, also add the platform entry):

```bash
hermes config set API_SERVER_ENABLED true
hermes gateway restart
```

3. Make it reachable from your phone — either on the same network (find the box's IP: the API listens on `:8642`) or through a tunnel/Cloudflare to your Hermes domain.

**In the app** (the quick-onboarding screen):

4. Paste the server URL (e.g. `http://192.168.1.112:8642`) and the API key → **Connect**. That's it. You're paired; every later turn runs as the real agent — tools, memory, scheduled jobs.

Non-Hermes endpoint? Turn off "Hermes Agent", type the model name, same flow.

## Build

```bash
brew install xcodegen
xcodegen generate
open LocalAgent.xcodeproj   # or build headless on the Mac mini
```

First release pipeline (same shape as the health app): `scripts/bootstrap_and_upload.sh` — xcodegen generate → archive (automatic signing, team Y4KNF8GPPR) → App Store Connect upload via API key. App Store Connect needs the bundle id `com.getzoro.localagent` registered once (app record "Local Agent"); TestFlight follows.

## Repo layout

- `HermesMobile/Sources/` — the whole app, SwiftUI: onboarding pairing form, keychain-backed profiles, SSE streaming chat, on-device history
- `project.yml` — XcodeGen spec (single target, iOS 17+)
- `HermesMobile/Resources/Assets.xcassets` — app icon

## License

Private for now — same developer account tooling as the other getzoro apps.