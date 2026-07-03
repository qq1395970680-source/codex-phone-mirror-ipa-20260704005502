# Codex Phone Mirror

这是一个免费的本地/远程方案：Windows 端捕获当前 Codex 窗口，iPhone 端通过浏览器、桌面 WebClip，或后续编译出的 WKWebView IPA 访问并控制它。

## 当前能力

- 同网络访问：直接打开电脑局域网地址。
- 不同网络访问：支持 Cloudflare Quick Tunnel 临时公网地址，不需要账号或域名。
- 私有远程访问：支持 Tailscale 免费组网，手机和电脑像在同一内网。
- 流畅模式：优先 WebSocket 推流和控制，失败时自动回退 MJPEG。
- 手机端视频预设：`Fast`、`Balanced`、`Sharp` 可运行时切换。
- 安全：远程模式默认使用长随机 token，不再使用 6 位 PIN。

## 不同网络，最快启动

在 PowerShell 运行：

```powershell
cd "C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\codex-phone-mirror"
.\Start-CodexMirror-Cloudflare.ps1
```

脚本会：

1. 准备 Python 虚拟环境和依赖。
2. 下载免费的 `cloudflared.exe` 到 `tools` 目录。
3. 启动只监听本机的 Codex Mirror。
4. 创建一个 `https://*.trycloudflare.com` 临时远程地址。

手机用输出的 `Remote URL` 打开即可。不要把这个 URL 发给别人，因为 URL 里带有可控制电脑窗口的 token。

停止：

```powershell
.\Stop-CodexMirror.ps1
```

## 更安全的长期方案

如果你愿意在电脑和 iPhone 上登录同一个免费 Tailscale 账号：

```powershell
.\Start-CodexMirror-Tailscale.ps1
```

如果电脑还没装 Tailscale：

```powershell
.\Start-CodexMirror-Tailscale.ps1 -InstallTailscale
```

Tailscale 通常比公网临时隧道更安全、更稳定，但第一次需要你在手机和电脑上登录。

## 同 Wi-Fi 启动

```powershell
.\Start-CodexMirror.ps1
```

如果要短 6 位 PIN：

```powershell
.\Start-CodexMirror.ps1 -ShortPin
```

## 流畅度参数

Cloudflare 远程模式默认参数偏向低延迟：

- `-Fps 16`
- `-Quality 50`
- `-MaxWidth 960`

手机端底部按钮也可以直接切换：

- `Fast`：低带宽、低延迟优先。
- `Balanced`：日常操作。
- `Sharp`：画面清晰优先，带宽占用更高。

网络差时也可以启动时手动降低：

```powershell
.\Start-CodexMirror-Cloudflare.ps1 -Fps 12 -Quality 55 -MaxWidth 960
```

网络好时可以提高：

```powershell
.\Start-CodexMirror-Cloudflare.ps1 -Fps 24 -Quality 68 -MaxWidth 1500
```

## IPA 状态

已经生成了真正的 iOS WKWebView 客户端工程：

```text
ios\CodexMirror
```

但当前这台 Windows 环境没有 Xcode、iOS SDK、iOS arm64 编译器和签名工具链，所以这里不能诚实地产出可安装的真实 IPA。IPA 需要一个编译后的 iOS Mach-O 可执行文件；单纯把网页和 plist 压缩成 `.ipa`，TrollStore 也不会把它变成能启动的 App。

在 macOS + Xcode 上免费打包：

```bash
cd ios/CodexMirror
chmod +x Build-TrollStore-IPA.sh
./Build-TrollStore-IPA.sh
```

输出：

```text
CodexMirror-TrollStore.ipa
```

安装到 TrollStore 后，打开 App，点右上角齿轮，粘贴 `Start-CodexMirror-Cloudflare.ps1` 输出的 Remote URL。

## 免费云端打包 IPA

如果你没有 Mac，可以把本目录推到一个公开 GitHub 仓库，然后打开 Actions 里的 `Build TrollStore IPA`。公开仓库使用 GitHub-hosted 标准 runner 是免费的，workflow 已经放在：

```text
.github\workflows\build-trollstore-ipa.yml
```

推荐先导出干净仓库，避免把当前远程 token、日志、虚拟环境一起传上去：

```powershell
.\Export-CleanRepo.ps1
```

如果你已经有一个空 GitHub 仓库，可以直接推送：

```powershell
.\Publish-GitHubRepo.ps1 -RemoteUrl "https://github.com/YOUR_USER/YOUR_REPO.git"
```

如果你要用 token 让脚本自动等待 Actions 并下载 IPA，先运行：

```powershell
.\Setup-GitHubAndBuild.ps1
```

或者分步运行：

```powershell
.\Save-GitHubToken.ps1 -Repository "YOUR_USER/YOUR_REPO"
.\Build-IPA-With-GitHubApi.ps1
```

导出位置：

```text
C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\codex-phone-mirror-repo
C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\codex-phone-mirror-repo.zip
```

注意：

- 推送前不要提交 `remote-current.txt`，里面有当前控制 token；`.gitignore` 已经排除了它。
- workflow 会在 macOS runner 上运行 Xcode，输出 `CodexMirror-TrollStore-IPA` artifact。
- 这个 IPA 是给 TrollStore 使用的客户端壳，真正画面和控制仍然由 Windows 端 `server.py` + Cloudflare/Tailscale 提供。

## 文件说明

- `server.py`：Windows 端镜像和控制服务。
- `Start-CodexMirror-Cloudflare.ps1`：不同网络免费远程模式。
- `Start-CodexMirror-Tailscale.ps1`：免费私有组网模式。
- `Start-CodexMirror.ps1`：同 Wi-Fi/局域网模式。
- `Stop-CodexMirror.ps1`：停止本项目启动的服务。
- `Export-CleanRepo.ps1`：导出可上传 GitHub 构建 IPA 的干净仓库。
- `Publish-GitHubRepo.ps1`：把干净仓库推到已有 GitHub remote。
- `Save-GitHubToken.ps1`：用 Windows DPAPI 加密保存 GitHub token。
- `Build-IPA-With-GitHub.ps1`：推送、触发 Actions、下载 IPA。
- `Build-IPA-With-GitHubApi.ps1`：只走 `api.github.com` 的推送、触发 Actions、下载 IPA 流程。
- `Setup-GitHubAndBuild.ps1`：打开 GitHub 页面、保存 token、自动构建 IPA 的向导。
- `IPA_BUILD_BLOCKER.md`：当前无法在 Windows 本机直接生成 IPA 的证据和解锁条件。
- `ios\CodexMirror`：iOS IPA 客户端工程。
- `.github\workflows\build-trollstore-ipa.yml`：免费 GitHub Actions IPA 构建流程。
