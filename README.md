# WeChatTweak-Next

基于 [sunnyyoung/WeChatTweak](https://github.com/sunnyyoung/WeChatTweak) 2.x 维护的 macOS 微信命令行补丁工具，适配微信 4.2.x，同时保留原版 3.x 构建配置。

## 功能

- 防撤回（静默保留原消息，不显示额外撤回提示）
- 多开（克隆到 `~/Applications/` 并改写 Bundle ID，保留沙盒隔离，不修改 `/Applications/WeChat.app`）
- 阻止自动更新（清理副本 `Info.plist` 中的 Sparkle 更新配置；`270627` 同时修补更新入口）

## 安装

### Homebrew

```bash
brew install drstrangerujn/tap/wechattweak
brew upgrade wechattweak
```

### 安装脚本

```bash
curl -fsSL https://raw.githubusercontent.com/drstrangerujn/WeChatTweak-Next/main/install.sh | bash
```

### 手动下载

在 [Releases](https://github.com/drstrangerujn/WeChatTweak-Next/releases) 下载 `wechattweak-*-macos-universal.tar.gz`（通用二进制，支持 Apple Silicon 与 Intel）解压运行。若浏览器下载触发系统拦截，先执行：

```bash
xattr -d com.apple.quarantine ./wechattweak
```

### 源码构建

需要 macOS 12 及以上系统与 Swift 6 工具链：

```bash
swift build -c release --arch arm64 --arch x86_64
swift test
```

## 用法

```bash
wechattweak versions                  # 查看当前与支持的微信构建号
wechattweak inspect                   # 检查当前微信状态（只读）
wechattweak patch --dry-run           # 预检，不写入文件
wechattweak patch                     # 生成独立副本 ~/Applications/WeChat (Tweaked).app
wechattweak patch --open              # 生成并启动
wechattweak patch --features revoke   # 只启用防撤回
wechattweak patch --remote            # 使用 GitHub 最新 config.json
wechattweak multi --count 2           # 生成两个独立多开副本
wechattweak restore                   # 删除默认副本（--instance N 指定编号）
```

如需直接修改原版应用，可使用 `wechattweak patch --in-place` 与 `wechattweak restore --in-place`。

## 支持版本

| Build | 版本 | 架构 |
| --- | --- | --- |
| `270692` | 4.2.1.100 | arm64 / x86_64 |
| `270691` | 4.2.1.99 | arm64 |
| `270690` | 4.2.1.98 | arm64 |
| `270627` | 4.2.1.35（App Store） | arm64 / x86_64 |
| `270604` | 4.2.1 | arm64 |
| `31927` / `32281` / `32288` / `31960` / `34371` | 3.x | arm64（原版配置） |

修改根目录 `config.json` 后运行 `./scripts/sync-config.sh` 同步内嵌配置，再运行 `swift test` 校验。

## 致谢

- [sunnyyoung/WeChatTweak](https://github.com/sunnyyoung/WeChatTweak)（AGPL-3.0）：CLI 结构与 3.x 配置
- [plumblossom26/WCRefine-For-Mac](https://github.com/plumblossom26/WCRefine-For-Mac)（MIT）：4.2.x 防撤回偏移与克隆重签方案参考

## License

[AGPL-3.0](LICENSE)
