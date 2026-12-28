# 团子 Mochi · DeskPet 官方示例宠物包

一组原创的桌面宠物图片，用来体验 DeskPet 的「自定义图片」功能。所有素材由 `scripts/generate-mochi-sample.swift` 绘制，随 DeskPet 项目按 MIT 许可提供，不含任何第三方角色形象。

## 文件

- `mochi-super-happy.png` — 超级快乐
- `mochi-happy.png` — 快乐
- `mochi-calm.png` — 平和
- `mochi-sad.png` — 悲伤
- `mochi-very-sad.png` — 非常悲伤
- `mochi-happy-bounce.gif` — 挥爪弹跳动图（可分配给任意一种心情）

## 使用方法

> v0.9.1 起，DeskPet 已内置这份示例包：直接打开 **设置 → 自定义图片**，点 **添加示例包** 即可离线一键导入并自动套用（未分配的心情会被补齐，已有分配不会被覆盖，全程无需联网）。下面的手动步骤仍适用于旧版本或自己解压导入。

1. 打开 DeskPet → 右键 → **设置…**（⌘,）→ 左侧 **自定义图片**。
2. 点 **添加图片…**，一次选中五张 PNG 和 GIF 动图；新添加的图片会立即保存到图库。
3. 在上方五个心情预览卡片中选中一个心情，然后左键点击下方图库里对应的图片；也可以右键图库图片直接设为任意心情。
4. 给想用动图的心情分配 `mochi-happy-bounce.gif`，点 **保存更改** 生效。动图会按帧时长持续播放，图库中带 **GIF** 徽标；开启系统「减弱动态效果」时冻结在第一帧。
5. 想恢复内置猫咪：点 **恢复默认猫咪**。

所有图片只保存在本机 `~/Library/Application Support/DeskPet/custom-images/`，不上传、不联网。你可以修改这些图片或用自己的画替换，也欢迎基于它们做新的宠物包。