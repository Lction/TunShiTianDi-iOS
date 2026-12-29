# iOS 未签名构建

项目使用纯 2D 与 GL Compatibility 渲染器。iOS 构建需要 macOS、Xcode、Godot 4.8 标准版以及 Godot 4.8 的 iOS 导出模板。最低部署版本由 Godot 模板决定，当前为 iOS 15.0，仅构建真机 `arm64`。

## 触屏与设置

iOS 与 Android 共用同一套触控实现：左下方向盘、A 确认、B 菜单/返回；设置中可选择虚拟按键的「自动」「开启」「关闭」、十字键或滑动移动，以及交换 A、B 的位置。进入游戏后按 B 打开行军菜单，最后一项是「设置」。

竖屏时游戏画面贴在顶部安全区，虚拟方向盘和 A、B 移到下方独立区域，不再叠在地图上。菜单、对白和战斗界面显示在上方画面内，横屏保持原有布局，旋转时自动切换。

竖屏视野可在 **设置 → 画面设置 → 竖屏视野** 中切换，默认「均衡 3:2」：

- 标准 4:3：画面最大、文字最大，左右视野接近原版 4:3 基准
- 均衡 3:2：画面和左右视野的折中（默认）
- 宽屏 16:9：左右视野更宽，画面更矮
- 横屏同宽：与同一设备横屏时的宽画布完全一致，左右视野最宽，但画面和文字最小

两侧多出的主要是宽屏附加视野；战斗、菜单和原版 4:3 基准下的地图内容不会被裁掉。

键盘和手柄按键、摇杆方向在「设置 → 按键映射」中修改。iOS 手柄由 Godot 引擎通过系统手柄框架接入，蓝牙手柄需先在 iOS 系统设置中完成配对。

## 导出未签名 IPA

在仓库根目录运行：

```bash
./tools/export_ios_unsigned.sh
```

- 脚本会重新导入资源，调用 Godot 的「iOS」预设生成 Xcode 工程，再以 `CODE_SIGNING_ALLOWED=NO` 编译 Release 配置，最后打包为 `build/ios/TunShiTianDi-<版本号>-unsigned.ipa` 并生成同名 `.sha256` 文件。
- 可用 `GODOT=/path/to/Godot` 指定 Godot 可执行文件；默认查找 `godot` 命令和 `/Applications/Godot.app`。
- 「iOS」预设中的 `application/export_project_only=true`，因此 Godot 只生成 Xcode 工程，不直接产出 IPA。`application/app_store_team_id` 当前为占位值；Godot 要求该项非空，真正签名发布时请改用自己的 Team ID。

导出的 IPA 未签名，不能直接安装到设备或上传 App Store。需要在 Xcode 中配置自己的开发者证书和描述文件，或使用其他重签工具签名后再安装。

## GitHub Actions 自动构建

[`.github/workflows/ios.yml`](../.github/workflows/ios.yml) 提供未签名 IPA 的自动构建：

- 在 Actions 页面手动运行 `iOS unsigned IPA`；
- 推送 `v*` tag 时自动构建，并把 IPA 和 `.sha256` 上传到对应的 GitHub Release，同时所有构建都会上传为 Actions Artifact；
- 工作流会下载 Godot 4.8 编辑器和 iOS 导出模板，然后调用 `tools/export_ios_unsigned.sh`。不需要配置 Apple 签名密钥。

## 竖屏触屏测试

在桌面窗口用触控预览运行竖屏布局测试（需要可用窗口，不能用 `--headless`）：

```bash
godot --path . --windowed --resolution 432x768 --rendering-method gl_compatibility \
  -s res://tests/smoke/ios_portrait_smoke.gd -- --touch-controls
```

测试会检查竖屏画面贴顶、虚拟按键位于下方安全区、方向键与 A/B 命中、菜单和设置入口，以及旋转回横屏后布局正常；截图输出到 `build/ios/portrait-preview/`。

## 已知问题

Godot 4.8 官方 iOS 导出模板的模拟器切片不一致：`libgodot` 的模拟器库只有 `x86_64`，`AccessKit` 的模拟器库只有 `arm64`，因此模拟器构建会在链接阶段失败。真机 `arm64` 工程不受影响；脚本只验证真机构建。

Godot 4.8 首次重新导入资源时，可能更新部分 `.import` 文件中的默认导入参数；这些改动与 iOS 适配无关，提交前可按需还原。
