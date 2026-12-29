# 《吞食天地》HD-2D · iOS 版

[![iOS unsigned IPA](https://github.com/Lction/TunShiTianDi-iOS/actions/workflows/ios.yml/badge.svg)](https://github.com/Lction/TunShiTianDi-iOS/actions/workflows/ios.yml)

本项目是基于 [Quantum-Links/TunShiTianDi.Godot](https://github.com/Quantum-Links/TunShiTianDi.Godot) 开发的 iOS 适配版本。原项目《吞食天地》HD-2D 版由 **林克斯** 制作，是非官方同人作品；本仓库不是原项目的官方发布，iOS 适配与构建脚本由 AI 协助完成。

> **需要安卓、Windows 或其他平台版本？**  
> 请前往原项目查看完整说明和下载：  
> [原项目源码](https://github.com/Quantum-Links/TunShiTianDi.Godot) · [原项目发布页](https://github.com/Quantum-Links/TunShiTianDi.Godot/releases)

## 本仓库内容

- 基于原项目 `main` 分支提交 `7402c53`（项目版本 `1.0.7`）保留完整 Godot 4.8 游戏源码和资源。
- 只保留 iOS 相关内容：
  - iOS 导出预设；
  - 触屏、安全区、横屏/竖屏布局和竖屏视野设置适配；
  - 未签名 IPA 导出脚本和 [iOS 构建说明](tools/BUILD_IOS.md)。
- 已移除 Android、Windows、Linux 的导出预设、构建脚本、构建说明、Windows 辅助脚本和 Linux CI；其他平台请使用原项目。

## iOS 版功能

- 与 Android 版共用虚拟方向键、A/B、触屏设置、按键映射和手柄输入。
- 支持横屏和竖屏：竖屏时游戏画面贴顶，虚拟按键移到画面下方安全区，菜单、对白和战斗界面保持在画面内。
- 竖屏视野可在「设置 → 画面设置 → 竖屏视野」切换：标准 4:3、均衡 3:2（默认）、宽屏 16:9、横屏同宽。
- 支持 iOS 系统识别的手柄（如蓝牙/MFi 手柄），默认使用手柄时自动隐藏虚拟按键。
- 进入游戏后按 B 打开行军菜单，最后一项是「设置」。

## 下载与构建

本仓库源码本身不包含 IPA；可通过 GitHub Actions 或本地脚本构建。构建产物均为未签名版本，不能直接安装或上架，需要用自己的证书和描述文件重签后再安装。

GitHub Actions 提供未签名真机 `arm64` IPA 的自动构建：

- 在 GitHub 的 **Actions → iOS unsigned IPA → Run workflow** 手动触发；
- 推送 `v*` tag 时自动构建，并把 IPA 和 `.sha256` 附加到对应的 GitHub Release；
- 每次构建的 IPA 也会作为 Actions Artifact 上传。

本地构建需要 macOS、Xcode、Godot 4.8 标准版和对应 iOS 导出模板，然后在仓库根目录运行：

```bash
./tools/export_ios_unsigned.sh
```

脚本会输出 `build/ios/TunShiTianDi-<版本>-unsigned.ipa` 和同名 `.sha256` 文件。详细说明见 [tools/BUILD_IOS.md](tools/BUILD_IOS.md)。

## 许可与致谢

- 原项目《吞食天地》HD-2D 版及其原创代码、美术、音乐、字体等内容的权利归 [原项目](https://github.com/Quantum-Links/TunShiTianDi.Godot) 作者、贡献者和各自权利人所有。
- 本仓库保留原项目的 [LICENSE](LICENSE) 和 [THIRD_PARTY.md](THIRD_PARTY.md)；原创程序代码按 0BSD 许可发布，游戏素材与第三方内容的权利范围见 `THIRD_PARTY.md`。
- 感谢原项目作者 **林克斯** 以及所有贡献者。完整的玩法说明、更新记录和素材许可请查看原项目。
- iOS 适配、竖屏布局与构建脚本由 AI 协助完成；如发现问题，欢迎在本仓库提交 Issue。
