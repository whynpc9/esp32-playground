# Tidepool · 赛博鱼缸

HoloCubic 的离线像素鱼缸，灵感来自[宋夏天的 ESP32 教程](https://x.com/songsummer920/status/2132804228263657746)中 36–42 秒的白斗鱼和投喂片段。白斗鱼、小丑鱼、金鱼和三条霓虹灯鱼各自巡游。尾扇和水草随时间摆动，气泡从礁石旁升起。画面没有菜单和文字，不播放声音。

![日景与月光模式的 Lua 模拟画面](preview.png)

## 安装与操作

适用于运行 ClocTeck Cubic Control 的 320 × 240 HoloCubic。固件需要支持 [Lua 按键与文件接口](https://github.com/clocteck/holocubic-apps/blob/main/README_LUA.md)和 [LVGL 画布、黑色透明键及快照接口](https://github.com/clocteck/holocubic-apps/blob/main/README_LVGL.md)。

1. 将 ZIP 解压到 SD 卡的 `apps/`，或通过 DevTools 将 [package](package/) 中的四个文件上传至 `/sd/apps/tidepool/`。检查路径为 `/sd/apps/tidepool/app.info`。
2. 在启动器短按下方向键重新扫描，打开「赛博鱼缸」（Tidepool）。升级前先退出应用。

| 短按 | 效果 |
| --- | --- |
| ← / ↑ / → | 在左侧、中央、右侧撒食。鱼吃到后会冒出爱心。再次投喂会替换剩余饲料。 |
| ↓ | 切换日景与月光。月光下水草变蓝，珊瑚间出现发光浮游生物。 |

应用不接管 HOME 键。使用系统退出方式或控制面板即可返回。重新打开时恢复日景。

## 开发与预览

[main.lua](package/main.lua) 以 160 × 120 为绘图坐标，每个像素放大两倍。静态水体和海床在启动时读入一块隐藏画布，和前台画布各占 150 KiB。鱼身与尾鳍使用 36 个缓存姿势，转身时动态绘制，退出时释放快照。只在修改 [reef.py](reef.py) 的布景后才需重新生成 `package/reef.rgb565`。

在本目录运行以下命令。预览和测试使用 Lupa 执行包内 Lua，生成 MP4 还需要 FFmpeg。

```sh
python3 -m venv .venv
.venv/bin/python -m pip install lupa Pillow
.venv/bin/python preview.py --check
mkdir -p build
.venv/bin/python preview.py | ffmpeg -y -f rawvideo -pix_fmt rgb24 -s 320x240 -r 25 -i - \
  -vf scale=640:480:flags=neighbor -vcodec libx264 -crf 13 -pix_fmt yuv420p -movflags +faststart build/tidepool.mp4
python3 ../../../.agents/skills/holocubic-dev/scripts/pack.py .
```

`--check` 模拟 20 分钟，轮流在三个位置投喂，检查吃食反馈、明暗切换、画布帧配对、毫秒计数器回绕和资源清理。20 秒视频预览还会在最后模拟入口重载、长暂停和重复退出。

## 验证记录

2026-12-16 本地 Lua 5.3 模拟通过 30,000 次定时更新、60 次明暗切换和 360 次吃食检查。实机已安装并启动 1.0.1，SD 卡的四个正式文件均已回读比对。临时计时和绘制记录已移除。

| 实机计时版本 | 采样时长 | 画布提交次数 | 平均每秒提交 | 最慢一帧 | 超过 40 毫秒 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 初版 | 21.052 秒 | 294 | 14.0 | 107 毫秒 | 294 |
| 缓存背景与鱼姿后 | 21.011 秒 | 521 | 24.8 | 73 毫秒 | 40 |

计时范围是 Lua 定时回调开始到画布提交完成，覆盖巡游、程序触发的投喂和月光模式。已回读设备的绘制指令并在本地重建三种画面。未测量面板刷新率，未验证实体按键或拍摄棱镜成像。
