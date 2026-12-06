# 用 GitHub Actions 构建 macOS arm64 安装包

本目录就是**一个可直接推送的 GitHub 仓库**：根目录有 `package.json`、`src/`、`electron-builder.yml`，`.github/workflows/mac-arm64.yml` 已配好。

构建在 **macos-14**（Apple Silicon）上进行，产出：

```
MeetingCopilot-0.2.0-beta.2-mac-arm64.pkg
MeetingCopilot-0.2.0-beta.2-mac-arm64.dmg
```

---

## 方式一：网页上传（不用装 git）

1. 打开 https://github.com/new
   - 仓库名随意，比如 `mc-mac-build`
   - 选 **Private**（或 Public，macOS runner 都可用）
   - 不要勾选任何初始化文件

2. 进入新仓库 → **Add file → Upload files**
   把本目录**所有内容**（含 `.github` 文件夹）拖进去 → Commit

   > 注意：`.github` 以点开头，Windows 资源管理器默认隐藏，需要开启“显示隐藏项目”后上传。
   > 若无法上传该目录，改用“方式二”或手工新建 `.github/workflows/mac-arm64.yml` 并粘贴内容。

3. 打开 **Actions** 标签 → 左侧选 `mac-arm64-installer` → 右侧 **Run workflow** → 绿色按钮

4. 等 15–30 分钟，任务完成后进入该次运行页面，页面底部 **Artifacts** 下载
   `MeetingCopilot-mac-arm64.zip`，解压即得 pkg 与 dmg

---

## 方式二：命令行（有 git 的话）

```bash
cd MeetingCopilot-CI-Mac
git init
git add -A
git commit -m "build mac arm64"
git branch -M main
git remote add origin https://github.com/<你的账号>/mc-mac-build.git
git push -u origin main
```

推上去会自动触发一次构建（`on: push`）。

---

## 装到 Mac 上

下载到的包未签名，首次安装需解除隔离：

```bash
xattr -rd com.apple.quarantine ~/Downloads/MeetingCopilot-0.2.0-beta.2-mac-arm64.pkg
open ~/Downloads/MeetingCopilot-0.2.0-beta.2-mac-arm64.pkg
```

或右键 → 打开。

首次运行到「系统设置 → 隐私与安全性」授予：
- 屏幕录制（截图）
- 麦克风（录音）

---

## 工作流做了什么

| 步骤 | 内容 |
|---|---|
| 1 | 打印 runner 架构与 macOS 版本（确认是 arm64） |
| 2 | Node 22 + `npm ci` |
| 3 | `npm run build`（electron-vite 编译） |
| 4 | `electron-builder --mac pkg dmg --arm64` |
| 5 | 校验产物：`lipo -archs` 确认 arm64、`PlistBuddy` 打印 `LSMinimumSystemVersion`、`pkgutil` 检查 pkg 结构 |
| 6 | 上传 pkg/dmg 为 Artifact（保留 30 天） |

`electron-builder.yml` 里已设置：

```yaml
mac:
  minimumSystemVersion: "13.3.1"
  identity: null            # 不签名
  target:
    - target: pkg
      arch: [arm64]
    - target: dmg
      arch: [arm64]
```

---

## 这个方案能验证什么、不能验证什么

| 项 | 能否验证 |
|---|---|
| arm64 编译成功 | ✅ |
| pkg/dmg 生成 | ✅ |
| 应用二进制架构（lipo） | ✅ |
| 最低系统版本写入 Info.plist | ✅ |
| 安装后能否启动 | ❌ 需要真机 |
| 截图/录音权限 | ❌ 需要真机 |
| 系统音频回环（mac） | ❌ 源码本身未实现 |

也就是说：**能出包，但不能替代真机测试**。

---

## 常见问题

**Q: Actions 里找不到 workflow**
A: `.github/workflows/` 没上传成功。手动新建文件并粘贴 `mac-arm64.yml` 内容。

**Q: 报 `npm ci` 失败 EUSAGE**
A: 确认 `package-lock.json` 一起上传了（本目录里有）。

**Q: macOS runner 计费**
A: Public 仓库免费；Private 仓库 macOS 按 10 倍分钟计费（2000 分钟额度约等于 200 分钟 macOS）。

**Q: 想签名**
A: 需要 Apple Developer ID 证书，导入 Actions secrets 后去掉 `identity: null`。

**Q: 想每次打 tag 自动出包**
A: 把 workflow 的 `on:` 加上 `push: tags: ['v*']` 即可。
