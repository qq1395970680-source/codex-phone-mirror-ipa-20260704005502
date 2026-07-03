# Build the IPA with GitHub Actions

Use this when you do not have a Mac.

## One-time setup

1. Run:

```powershell
cd "C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\codex-phone-mirror"
.\Export-CleanRepo.ps1
```

If you already created an empty GitHub repository, you can export and push in one step:

```powershell
.\Publish-GitHubRepo.ps1 -RemoteUrl "https://github.com/YOUR_USER/YOUR_REPO.git"
```

If you want Codex to run the full build after you create a token, save the token locally with DPAPI encryption:

```powershell
.\Save-GitHubToken.ps1 -Repository "YOUR_USER/YOUR_REPO"
```

Then run:

```powershell
.\Build-IPA-With-GitHub.ps1
```

This writes the final IPA to:

```text
C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\CodexMirror-TrollStore.ipa
```

2. Upload the generated folder or zip to a new public GitHub repository:

```text
C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\codex-phone-mirror-repo
```

or:

```text
C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\codex-phone-mirror-repo.zip
```

3. In GitHub, open:

```text
Actions -> Build TrollStore IPA -> Run workflow
```

4. Download the artifact named:

```text
CodexMirror-TrollStore-IPA
```

5. Install `CodexMirror-TrollStore.ipa` with TrollStore.

## Why this exists

An IPA needs a compiled iOS executable. This Windows host can run the Windows mirror and create the iOS project, but it cannot compile an iOS Mach-O executable without an iOS SDK/Xcode-compatible toolchain.

GitHub Actions supplies a free macOS runner for public repositories, which can run Xcode and produce the IPA artifact.
