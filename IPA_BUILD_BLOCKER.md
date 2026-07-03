# IPA Build Blocker

The Windows host can run the mirror service, remote tunnel, and verification tests. It cannot produce a real installable IPA by itself because the iOS executable must be compiled for iPhoneOS.

## Current missing local tools

```text
xcodebuild=missing
swiftc=missing
clang=missing
ldid=missing
docker=missing
gh=missing
.NET iOS workload=missing
```

WSL is present only as an install/help stub and has no usable Linux distribution in this environment.

## What would unblock direct IPA creation

Any one of these is enough:

- A macOS machine with Xcode.
- A public GitHub repository where the included Actions workflow can run on a macOS runner.
- Another working iOS SDK + arm64 compiler + signing/package toolchain.

## Prepared path

This project already includes:

- `ios/CodexMirror`: the iOS WKWebView client project.
- `.github/workflows/build-trollstore-ipa.yml`: macOS Actions workflow that builds and uploads `CodexMirror-TrollStore.ipa`.
- `Export-CleanRepo.ps1`: exports a token-safe build repo.
- `Publish-GitHubRepo.ps1`: pushes the token-safe repo to an existing GitHub remote.

The remaining action is to provide or create an actual GitHub repository, then push the clean repo and run the workflow.
