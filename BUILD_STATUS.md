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
- Cloudflare Quick Tunnel re-started after IPA build and `/status` verified through current remote host.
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
- Mobile web controls were localized to Chinese.
- Portrait view now has a zoom/fit toggle; zoom mode makes the mirrored desktop window more readable on iPhone.
- Default Cloudflare stream quality was raised to `fps=18`, `quality=66`, `max_width=1280`.
- JPEG chroma subsampling was disabled for sharper text.
- Auto video mode now starts at balanced quality and can move between ultra, fast, balanced, and sharp.
- Current Cloudflare remote host was restarted and verified after the Chinese/clarity update.
- Tailscale was installed on Windows with `iphlpsvc` restored to Automatic/Running.
- Tailscale login is active on Windows.
- The iPhone `iphone14-pro-max` is visible on the same Tailscale network.
- Codex Mirror is now running in Tailscale mode on port `8765`.
- Current Tailscale `remote_url` is stored only in local `remote-current.txt`.
- Tailscale mode can allow clients from the Tailnet CGNAT range to open the mobile page without a PIN.
- Current short iPhone URL is intentionally omitted from this committable status file.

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

Latest Codex mobile shell build:

```text
..\Codex-TrollStore.ipa
```

Latest build metadata:

```text
repository=qq1395970680-source/codex-phone-mirror-ipa-20260704005502
run_id=28676216921
artifact_id=8072472122
commit=48765a3c7bd3c67c235600826eb7d09ae06fcd92
```

Latest local IPA verification:

```text
ipa_exists=true
has_payload=True
has_app=True
has_executable=True
has_infoplist=True
has_assets_car=True
bundle_id=local.codex.mobile
display_name=Codex
primary_icon=AppIcon
default_url=https://chatgpt.com/codex
custom_overlay_removed=True
```

Latest security cleanup:

```text
local_encrypted_github_token_file_deleted=True
```

Completion boundary for the exact requested goal:

```text
self_built_trollstore_ipa_created=True
desktop_name_codex=True
app_icon_present=True
fullscreen_official_codex_web_entry=True
official_chatgpt_mobile_app_binary_recreated=False
official_codex_remote_private_pairing_recreated=False
current_windows_codex_realtime_control_via_self_built_ipa=False
```

The last three items depend on official ChatGPT mobile app and Codex Remote pairing behavior, not on a public WebView interface.

iOS 16 fallback web app profile:

```text
..\Codex-WebClip.mobileconfig
label=Codex
url=https://chatgpt.com/codex
fullscreen=True
icon_present=True
```

The TrollStore IPA was built successfully by GitHub Actions through the API-only build script.

```text
..\CodexMirror-TrollStore.ipa
```

Build metadata:

```text
repository=qq1395970680-source/codex-phone-mirror-ipa-20260704005502
run_id=28673846248
artifact_id=8071652938
commit=b4fc10512b0d5f0540b1e6a4ac976fabe35730da
```

Local IPA verification:

```text
ipa_exists=true
entry_count=7
has_payload=True
has_app=True
has_executable=True
has_infoplist=True
bundle_id=local.codex.mirror
display_name=Codex Mirror
```

Security cleanup:

```text
local_encrypted_github_token_file_deleted=True
```
