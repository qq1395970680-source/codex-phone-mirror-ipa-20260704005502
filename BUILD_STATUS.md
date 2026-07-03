# Build Status

## Verified on this Windows host

- `server.py` syntax check passed.
- Local WebSocket stream works.
- Cloudflare Quick Tunnel remote status endpoint works.
- Cloudflare Quick Tunnel remote WebSocket stream works.
- Cloudflare mobileconfig contains the remote HTTPS URL, not `127.0.0.1` or `192.168.*`.
- iOS `Info.plist` parses successfully.
- Runtime video presets are implemented: `fast`, `balanced`, `sharp`.
- Runtime auto video mode is implemented with `auto`, `ultra`, `fast`, `balanced`, and `sharp`.
- Remote preset switching verified: initial `fast` -> `sharp` -> `fast`.
- Remote Fast mode WebSocket sample received 4 JPEG frames averaging about 45.3 KB.
- Remote Auto mode verified: simulated low client FPS dropped stream to `ultra`.
- Remote Ultra mode WebSocket sample received 4 JPEG frames averaging about 29.3 KB.
- Cloudflare mobileconfig re-verified after restart: remote HTTPS URL present, local addresses absent.
- GitHub Actions IPA workflow is present at `.github/workflows/build-trollstore-ipa.yml`.
- Sanitized source zip is present at `..\codex-phone-mirror-source.zip`.
- Sanitized source zip was checked for live Cloudflare URLs/tokens and excludes them.
- Clean GitHub repository export script is present at `Export-CleanRepo.ps1`.
- Existing GitHub repository publish script is present at `Publish-GitHubRepo.ps1`.
- IPA build blocker evidence is present at `IPA_BUILD_BLOCKER.md`.
- Clean GitHub repository folder is present at `..\codex-phone-mirror-repo`.
- Clean GitHub repository zip is present at `..\codex-phone-mirror-repo.zip`.
- Clean GitHub repository export was checked for the current live Cloudflare URL/token and excludes them.
- Clean GitHub repository zip was checked for the workflow, iOS project, publish script, and blocker evidence.
- iOS client starts as a fullscreen shell, asks for the Remote URL on first launch, hides the status bar, and enables `CADisableMinimumFrameDurationOnPhone`.

Current remote URL is stored locally in:

```text
remote-current.txt
```

Do not commit `remote-current.txt`; it contains a live control token.

## IPA status

The iOS WKWebView client source and Xcode project are present at:

```text
ios\CodexMirror
```

This Windows host cannot produce a real installable IPA because these required tools are missing:

```text
xcodebuild=missing
clang=missing
ldid=missing
swiftc=missing
docker=missing
gh=missing
.NET iOS workload=missing
```

A real IPA needs a compiled iOS Mach-O executable inside `Payload/CodexMirror.app`. Creating a zip with plist and web files only would not be a working TrollStore app.

Build on macOS with:

```bash
cd ios/CodexMirror
chmod +x Build-TrollStore-IPA.sh
./Build-TrollStore-IPA.sh
```

Or push this project to a public GitHub repository and run:

```text
Actions -> Build TrollStore IPA -> Run workflow
```
