# DeskPet

**简体中文** · [English](README.md) · [项目介绍页](https://allenwei777.github.io/DeskPet/)

一个 macOS 桌面宠物：透明无边框、始终置顶、跨桌面空间、可拖拽、点击有反应，不占 Dock 图标。可选坐在屏幕边缘、沿边缘蠕动攀爬，情绪会随星期自动变化。

![DeskPet 截图](docs/assets/screenshot.png)

![DeskPet 演示 —— 周一至周五情绪自动切换](docs/assets/demo.gif)

纯 Swift + AppKit 实现，无任何第三方依赖，全部内容用 `NSBezierPath` 程序绘制。

## 功能

- 无边框透明窗口，浮在其他窗口之上，跟随所有桌面空间
- 按住拖动到任意位置，松手后记住位置；重启恢复
- 单击跳一下 + 冒气泡，右键打开菜单
- 大小五档：超小 50% / 小 70% / 标准 100% / 大 140% / 超大 180%
- 可选屏幕边缘贴靠（默认关闭）：松手在屏幕任意一边附近，猫咪会贴靠过去，四边都用同一套坐姿按方向旋转；拖走即恢复悬浮
- 可选屏幕边缘蠕动/攀爬（默认关闭）：像毛毛虫一样一伸一缩地沿屏幕四边顺时针转圈挪动，角落平滑转向，右键菜单可调速度，拖动立即停止
- 情绪值体系（五档：超级快乐 / 快乐 / 平和 / 悲伤 / 非常悲伤），表情、动作、气泡文案随情绪变化
- 每日自动情绪（默认开启）：按星期自动切档

## 安装（下载即用）

1. 到 [Releases](https://github.com/allenwei777/DeskPet/releases/latest) 下载 `DeskPet.dmg`（或 `DeskPet.zip`）。直链：[DeskPet.dmg](https://github.com/allenwei777/DeskPet/releases/latest/download/DeskPet.dmg)
2. 双击挂载，把 `DeskPet` 拖进「应用程序」
3. 首次打开会被 Gatekeeper 拦截（应用为 ad-hoc 签名、未公证），放行一次即可：
   - **macOS 15 Sequoia 及以上**：系统设置 → 隐私与安全性 → 滑到底部 → 点「仍要打开」→ 输入密码
   - **macOS 14 及以下**：在「应用程序」里右键 DeskPet → 打开 → 再点「打开」
   - 兜底：终端执行 `xattr -dr com.apple.quarantine /Applications/DeskPet.app`
4. 放行一次后即可正常双击启动

要求：macOS 13.0 及以上；通用二进制，Intel 与 Apple Silicon 均可运行。

## 使用

| 动作 | 效果 |
|---|---|
| 按住拖动 | 移动宠物，松手后记住位置 |
| 单击 | 跳一下 + 冒气泡 |
| 右键 | 菜单：心情 / 每日自动情绪 / 贴靠屏幕边缘 / 沿屏幕边缘蠕动 / 蠕动速度 / 摸摸头 / 切换情绪（测试） / 大小 / 重置位置 / 退出 |

### 大小与位置

- 右键 → 大小：超小 50% / 小 70% / 标准 100% / 大 140% / 超大 180%，切换时以底部中心为锚点缩放
- 位置拖动松手即存；重启恢复；若保存的位置不在任何屏幕可见区域则回到右下角
- 右键 →「重置位置（右下角）」一键还原
- 存储 key：`deskpet.window.scale`、`deskpet.window.origin.x/y`

### 屏幕边缘贴靠（默认关闭）

右键菜单勾选 **「贴靠屏幕边缘（上 / 下 / 左 / 右）」** 开启。

![屏幕边缘贴靠：上、下、左、右四边姿态](docs/assets/edge-sit.png)

- 开启后，把猫拖到当前屏幕**可见区域**的上、下、左、右任一边缘 36pt 范围内松手，会自动吸附到最近的边缘（上 / 下 / 左 / 右）并切换姿态：四边都用同一套坐姿，仅按方向旋转——底边 0°、顶边 180°、左边与右边各旋转 90°（朝向屏幕内侧）。
- **拖离边缘即恢复**普通悬浮姿态。吸附跟随猫所在的那块屏幕；多显示器各算各的可见区域。
- 吸附目标用的是 `visibleFrame`，不会藏到 Dock、菜单栏或刘海区域下面；离四边都超过阈值时保持落点不动。
- 坐姿状态下改大小会继续贴住同一边缘；「重置位置」也会解除坐姿；气泡始终正向显示，不会跟着旋转。
- 开关和当前停靠边缘会记住（`deskpet.window.edgeSitting`、`deskpet.window.seatEdge`）。默认关闭，老用户升级后仍是自由悬浮。

### 屏幕边缘蠕动（边缘攀爬，默认关闭）

右键菜单勾选 **「沿屏幕边缘蠕动」** 开启。它是独立开关，可以单独使用，也可以和「贴靠屏幕边缘」同时开启。

![屏幕边缘蠕动：底边与左边效果](docs/assets/edge-crawl.gif)

- 开启后，把猫松在任意可见边缘 36pt 范围内，它就会沿该边缘开始**蠕动式前进**：身体沿边缘方向拉长变窄、再收缩变宽，一伸一缩分节向前，速度约 15pt/秒，不追求写实的爪步动画。
- 如果开启时猫不在任何边缘附近，会**立刻吸附到当前屏幕最近的可见边缘**并开始蠕动，同时冒一个 `出发～` 气泡，避免勾选后毫无反应。
- 沿屏幕四边**顺时针转圈蠕动**：底边向右 → 右边向上 → 顶边向左 → 左边向下 → 回到底边，持续循环。到达角落时会短暂停顿（约 0.24 秒）并平滑旋转 90° 转到下一条边，不再在单边原路掉头；同样基于 `visibleFrame`，不会钻到 Dock、菜单栏或刘海下面。
- **速度可调**：右键 → **蠕动速度** 可选 `慢（0.6×）` / `标准（1×）` / `快（1.5×）` / `飞快（2×）`，切换后立即生效并冒一个「速度：…」小气泡，偏好保存在 `deskpet.window.crawlSpeedMultiplier`。
- **拖动优先**：开始拖动时立即停止蠕动并回到普通悬浮姿态，松手靠近边缘再重新开始；蠕动过程中单击仍会触发跳跃和气泡。
- 两个开关同时开启时，靠近边缘松手会进入蠕动；关闭蠕动后会保持坐姿不动。只开蠕动、未开贴靠时，关闭蠕动会恢复自由悬浮。
- 蠕动时改大小或跨屏使用仍会贴紧当前边缘；「重置位置」会解除贴靠。开关保存在 `deskpet.window.edgeClimbing`（默认关闭），当前边缘仍保存在 `deskpet.window.seatEdge`。

### 情绪值体系

情绪值 0~100 映射为五档：

| 档位 | 区间 | 表现 |
|---|---|---|
| 超级快乐 | 80~100 | 笑眼 `^ ^`、大微笑、浓腮红、头侧飘爱心、跳最高 |
| 快乐 | 60~79 | 高光眼、ω 微笑 |
| 平和 | 40~59 | 普通表情、腮红中等 |
| 悲伤 | 20~39 | 眼神黯淡无高光、嘴角下弯、一滴泪、腮红很淡 |
| 非常悲伤 | 0~19 | 闭眼、两滴泪、哭丧嘴、无腮红、跳很低、呼吸很慢 |

- 手动模式：点击/摸摸头 +6（0.35s 冷却）；无人互动每 2 分钟 -1
- 每日自动情绪（默认开启）按星期决定当天档位：

| 星期 | 档位 |
|---|---|
| 周一 | 非常悲伤 |
| 周二 | 悲伤 |
| 周三 | 平和 |
| 周四 | 快乐 |
| 周五 | 超级快乐 |
| 周六 | 超级快乐 |
| 周日 | 快乐 |

- 自动模式下点击不改数值（仍会跳 + 冒气泡），衰减暂停；过零点自动切换到新一天档位并冒气泡
- 右键菜单勾选「每日自动情绪（按星期）」可关闭，切回手动模式；再勾上立刻回到当天档位

## 隐私

- **不联网**：无任何网络请求代码
- **不读取本地文件**：不访问桌面、文档、下载等目录
- **不申请任何系统权限**：不使用摄像头、麦克风、通讯录、辅助功能等
- 唯一写入：`~/Library/Preferences/com.allenwei777.deskpet.plist`（保存大小、位置、情绪）
- 无第三方依赖、无统计上报

## 从源码构建

要求：macOS 13+；已安装 Xcode 或 Command Line Tools；仅在修改 `project.yml` 时需要安装 [xcodegen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）。

```bash
xcodegen generate      # 由 project.yml 生成 DeskPet.xcodeproj 和 Info.plist（可选）
./build.sh             # 构建 build/DeskPet.app
open build/DeskPet.app # 运行
./package.sh           # 打分发版：dist/DeskPet.zip 与 dist/DeskPet.dmg（通用架构 + ad-hoc 签名）
```

- 装了完整 Xcode：`build.sh` 走 `xcodebuild`
- 只有 Command Line Tools：自动回退为 `swiftc` 直接组装 `.app`
- `package.sh` 会同时编译 arm64 + x86_64 并 `lipo` 合成通用二进制

也可以直接用 Xcode 打开 `DeskPet.xcodeproj` 运行。

单元测试（需要完整 Xcode）：`xcodebuild test -project DeskPet.xcodeproj -scheme DeskPet -destination 'platform=macOS'`；提交 PR 时 CI 会自动运行。

## 目录结构

```
DeskPet/
  DeskPet/Sources/
    main.swift          程序入口
    AppDelegate.swift   透明置顶窗口配置、窗口大小与位置持久化
    PetView.swift       猫的绘制、动画、鼠标交互与右键菜单
    Mood.swift          情绪档位、每周自动情绪与持久化
  DeskPet/Info.plist    由 xcodegen 从 project.yml 生成
  DeskPetTests/         核心逻辑 XCTest 单元测试
  DeskPet.xcodeproj/    Xcode 工程（由 xcodegen 生成）
  project.yml           工程定义（改配置改这里）
  build.sh              本地构建脚本
  package.sh            分发包打包脚本
  docs/                 GitHub Pages 介绍页与 README 素材
  .github/workflows/    持续集成编译与自动发版流水线
```

## 参与贡献 · 路线图 · 更新日志

- 欢迎参与贡献，请先阅读 [CONTRIBUTING.md](CONTRIBUTING.md)
- 计划中的功能见 [ROADMAP.md](ROADMAP.md) 与 [Issues](https://github.com/allenwei777/DeskPet/issues)
- 版本变更见 [CHANGELOG.md](CHANGELOG.md)

## 许可

[MIT](LICENSE)
