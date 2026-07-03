# Codex Mirror iOS Client

This is a minimal WKWebView iOS client for the Codex Mirror host.

It exists because an IPA needs a real iOS executable. A Windows-only zip cannot become a working IPA unless it contains a compiled iOS app binary.

## Build IPA

On macOS with Xcode:

```bash
cd ios/CodexMirror
chmod +x Build-TrollStore-IPA.sh
./Build-TrollStore-IPA.sh
```

The script writes:

```text
../../CodexMirror-TrollStore.ipa
```

Install that IPA with TrollStore. Open the app, tap the gear button, and paste the current Remote URL from `Start-CodexMirror-Cloudflare.ps1` or the Tailscale URL from `Start-CodexMirror-Tailscale.ps1`.

## Build IPA Without a Mac

Push the project root to a public GitHub repository and run the included workflow:

```text
.github/workflows/build-trollstore-ipa.yml
```

The workflow uses a GitHub-hosted macOS runner to build `CodexMirror-TrollStore.ipa` and upload it as an artifact.

## Why the URL is editable

Cloudflare Quick Tunnel URLs are temporary and change each time the tunnel starts. Tailscale URLs are stable after login, but the token can change when the Windows bridge restarts.
