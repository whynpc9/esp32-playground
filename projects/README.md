# 设备项目

每个 `<设备>/<应用>/` 目录都是一个独立工程。同一设备的不同应用放在并列目录中。
设备名称尽量包含影响接线或驱动的硬件版本。应用的依赖、引脚配置和验证步骤随工程维护。

| 设备 | 应用 | 部署方式 |
| --- | --- | --- |
| HoloCubic | [Fireworks 烟花](holocubic/fireworks/) | Lua 应用包，复制到 SD 卡或通过 DevTools 上传 |
| HoloCubic | [Tidepool 赛博鱼缸](holocubic/tidepool/) | Lua 应用包，复制到 SD 卡或通过 DevTools 上传 |

创建 PlatformIO 固件工程的方法见[仓库首页](../README.md)。
