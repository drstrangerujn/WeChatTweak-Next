# WeChatTweak-Next

[sunnyyoung/WeChatTweak](https://github.com/sunnyyoung/WeChatTweak) 2.x 的续作，聚焦原版三个核心功能，适配微信 macOS **4.2.x** 并保留 **3.x** 旧构建兼容：

| 功能 | 4.2.x 做法 |
| --- | --- |
| **防撤回**（静默保留原消息） | `Contents/Resources/wechat.dylib` 字节补丁（撤回分支条件跳转 → 无条件跳转），双架构校验 |
| **多开** | `ditto` 克隆独立副本并改写 `CFBundleIdentifier` / 显示名，保留 App Sandbox 隔离，原版 `/Applications/WeChat.app` 全程只读 |
| **禁自动更新** | 写入副本 `Contents/Info.plist` 禁用 Sparkle 自动更新并清除 Feed/公钥；已核对构建（如 `270627`）同时对 `wechat.dylib` 中的更新入口做静态补丁 |

仅做以上三件事，不增加多余功能。

## 安装

预编译产物为单文件 Universal Binary（`arm64 + x86_64`，内置 `config.json`，无需 Xcode）。

### 1. Homebrew（推荐）

```bash
brew install drstrangerujn/tap/wechattweak
# 升级
brew upgrade wechattweak
```

### 2. 一行脚本安装

```bash
curl -fsSL https://raw.githubusercontent.com/drstrangerujn/WeChatTweak-Next/main/install.sh | bash
```

指定版本：

```bash
curl -fsSL https://raw.githubusercontent.com/drstrangerujn/WeChatTweak-Next/main/install.sh | bash -s -- v0.1.0
```

### 3. 手动下载 Release

从 [GitHub Releases](https://github.com/drstrangerujn/WeChatTweak-Next/releases) 下载 `wechattweak-*-macos-universal.tar.gz` 与 `SHA256SUMS.txt` 解压即可。
若通过浏览器下载后被 macOS Gatekeeper 拦截，可先执行：

```bash
xattr -d com.apple.quarantine ./wechattweak
```

### 4. 从源码构建

需要 macOS 12+ 与 Swift 6 工具链：

```bash
swift build -c release --arch arm64 --arch x86_64
# 产物位置：
swift build -c release --arch arm64 --arch x86_64 --show-bin-path
```

运行单元测试：

```bash
swift test
```

## 用法

```bash
# 查看版本
wechattweak --version

# 查看当前微信构建号与支持列表
wechattweak versions

# 只读体检：版本、SHA-256、每个补丁点状态
wechattweak inspect

# 直接拉取 GitHub main 分支最新 config.json（新微信适配后免重装）
wechattweak inspect --remote
wechattweak patch --remote

# 试打：执行完整预检，不写入任何文件
wechattweak patch --dry-run

# 生成独立副本（默认 ~/Applications/WeChat (Tweaked).app）
wechattweak patch

# 仅打防撤回（不改更新开关）
wechattweak patch --features revoke

# 生成指定编号副本，或批量生成多个独立副本
wechattweak patch --instance 1
wechattweak multi --count 2
wechattweak multi --count 2 --dry-run

# 使用自定义 config.json（支持本地路径或 http/https URL）
wechattweak inspect --config ./config.json

# 生成并立即打开
wechattweak patch --open

# 删除副本（或恢复 --in-place 备份）
wechattweak restore
wechattweak restore --instance 1
wechattweak restore --in-place
```

## 核心修正与设计

- **Clone-first + 原子替换**：克隆到同级临时目录，预检哈希与字节窗口通过后才写入，全部重签并校验通过后原子落位。
- **单独重签 `Contents/Resources/wechat.dylib`**：`codesign --deep` 会把 `Contents/Resources/` 下的 dylib 当作普通资源而漏签，导致 Apple Silicon 运行到补丁页时被 AMFI `SIGKILL`。本项目按由内向外顺序显式重签 `wechat.dylib` 与三个辅助 App，再签主 App 并严格校验。
- **保留沙盒与子组件权限**：导出并保留主 App 与 `XPlayer.app` / `WeChatAppEx.app` / `WeChatHelper.app` 的 `com.apple.security.app-sandbox`、`cs.allow-jit`、`inherit` 等权限，剥离绑定原 Team 的受限键（克隆模式同时剥离 `application-groups` 以确保容器彻底隔离）。
- **SHA-256 + 字节窗口双重校验**：先读前校验、写入后重读复核，支持幂等二次运行与 `--dry-run` 只读预检。
- **4.2.x 禁更新在沙盒内真正生效**：不再使用会被 `initSparkleConfigIfNeeded` 覆盖且落错沙盒域的 `defaults write`，改为修改 `Contents/Info.plist` 中的 Sparkle 开关并移除更新源与公钥。

## 支持的构建

| Build | 版本 | 架构 | 说明 |
| --- | --- | --- | --- |
| `270692` | 4.2.1.100 | arm64 + x86_64 | 防撤回 + `Info.plist` 禁更新 + 多开 |
| `270691` | 4.2.1.99 | arm64 | 防撤回 + `Info.plist` 禁更新 + 多开 |
| `270690` | 4.2.1.98 | arm64 | 防撤回 + `Info.plist` 禁更新 + 多开 |
| `270627` | 4.2.1.35（App Store） | arm64 + x86_64 | 防撤回（16 字节窗口）+ 5 处更新入口静态补丁 + `Info.plist` 禁更新 + 多开 |
| `270604` | 4.2.1 | arm64 | 防撤回 + `Info.plist` 禁更新 + 多开 |
| `31927` / `32281` / `32288` / `31960` / `34371` | 3.x | 主二进制 | 沿用原版 WeChatTweak 配置（盲写） |

> 说明：字节补丁式防撤回为静默防撤回——保留原消息不被撤回覆盖，不添加额外提示灰字。`270627`（Mac App Store）本身不含 `Sparkle.framework`，克隆改写 bundle ID 后亦不会随商店自动更新；对其更新入口同时做静态补丁与 `Info.plist` 清理作为双保险。

## 更新配置

修改根目录 `config.json` 后执行以下命令同步内嵌配置并跑测试：

```bash
./scripts/sync-config.sh
swift test
```

## 致谢

- [sunnyyoung/WeChatTweak](https://github.com/sunnyyoung/WeChatTweak)（AGPL-3.0）—— CLI 骨架与 3.x 旧构建配置
- [plumblossom26/WCRefine-For-Mac](https://github.com/plumblossom26/WCRefine-For-Mac)（MIT）—— 4.2.x 防撤回偏移参考及保留沙盒权限的 clone-first 重签思路

## License

AGPL-3.0（同原版 WeChatTweak）。
