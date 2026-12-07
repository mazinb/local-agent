# Local Agent

Native iOS client for a [Hermes Agent](https://hermes-agent.nousresearch.com) — or any OpenAI-compatible server. Pair by URL in two minutes, chat with the full agent (tools, memory, cron) from your phone.

Local-first: your servers and keys stay on your phone (iOS Keychain). No accounts, no telemetry, no middleman. One app, unlimited endpoints — a Hermes box at home, a friend's agent, or plain OpenAI-compatible APIs.

## Pairing — two minutes

### Fastest: ask your Hermes

Paste this into any conversation with your agent — it runs itself and replies with the paste-able block you need:

```text
Set up pairing for the Local Agent iOS app: add a fresh API_SERVER_KEY to
~/.hermes/.env, enable the api_server platform (hermes config set
platforms.api_server.enabled true), restart the gateway, then send me a
"Server URL / API key / Dashboard URL" block ready to paste into the app.
The agent API must be reachable from my phone (LAN IP or tunnel — tell me
whichever worked).
```

### Or do it by hand

**On the Hermes machine** (one-time setup so the agent exposes an API):

1. Add an API server key:

```bash
echo "API_SERVER_KEY=$(openssl rand -hex 24)" >> ~/.hermes/.env
```

2. Enable the API server platform and restart the gateway:

```bash
hermes config set platforms.api_server.enabled true
hermes gateway restart
```

3. Make it reachable from your phone — either on the same network (find the box's IP: the API listens on `:8642`) or through a tunnel/Cloudflare to your Hermes domain.

4. Optional but recommended: start the web dashboard if you want the full web app in a tab — port 9119 by default:

```bash
hermes dashboard --host 0.0.0.0 --port 9119
```

**In the app** (the quick-onboarding screen):

5. Paste the server URL + API key — or paste the whole setup text your agent sends back into **"Or paste setup info"**, and it fills the fields straight away. Hit **Connect**. Every later turn runs as the real agent — tools, memory, scheduled jobs. Add the **Dashboard URL** too and the full Hermes web app rides along as a second tab.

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