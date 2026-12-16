# Fireworks · 烟花

HoloCubic 的全屏 Lua 应用。启动后自动播放，每 10 秒编排 33 次升空，位置和角度逐轮变化。6 组金色喷泉各有 19 束尾焰，最后一段左右两侧接连齐放，中央以白金色大花收尾。画布为 320 × 240，背景为纯黑。应用离线运行，无音频。

## 安装

1. 解压发布包，将整个 `fireworks` 目录复制到 SD 卡的 `apps` 目录。也可以通过设备的 DevTools 在 `/sd/apps/fireworks/` 中上传 [package](package/) 内的三个文件。确保 `app.info` 直接位于该目录。
2. 在启动器短按下方向键重新扫描，选择 Fireworks。也可在控制面板的设备应用列表中打开或退出。
3. 更新时先退出应用，再替换文件。无需刷写固件或修改 DevRun。

目录与绘制接口参考 [ClocTeck 应用说明](https://github.com/clocteck/holocubic-apps#readme) 和 [LVGL Lua API](https://github.com/clocteck/holocubic-apps/blob/main/README_LVGL.md)。

## 调整效果

[main.lua](package/main.lua) 中的 `score` 按升空时间排序。每行依次设置秒数、目标横纵坐标、半径、外圈配色、内圈配色和可选的金色喷泉标志。坐标原点在左上角。开场从第 0.90 秒切入，首帧即有烟花。

小、中、大三种烟花分别用 32、48、64 个方向。内芯比外圈晚 0.15 秒绽放。拖尾按阻力和重力计算，长度随粒子变化。部分拖尾散出金色火星，燃尽时只绘制余烬，跨轮仍保留未熄灭的火星。

## 生成本地预览

在本目录运行以下命令，需要 Python 和 FFmpeg。预览使用 Lupa 执行同一份 Lua，由 Pillow 模拟线段和透明度。固定随机种子只用于预览，未模拟棱镜、背光和设备色深。

```sh
python3 -m venv .venv
.venv/bin/python -m pip install lupa Pillow
mkdir -p build
.venv/bin/python preview.py | ffmpeg -y -f rawvideo -pix_fmt rgb24 -s 320x240 -r 25 -i - \
  -vcodec libx264 -crf 12 -pix_fmt yuv420p -movflags +faststart build/fireworks.mp4
```

脚本生成 12 秒、300 帧，检查画布帧配对、非空画面、毫秒计数器回绕、跨轮播放与停止计时器。

## 实机验证

2026-12-16 在 HoloCubic 上通过局域网安装、启动、退出并重新启动。正式包已移除计时代码，三个部署文件均已回读比对。

| 计时版本 | 采样时间 | 画布绘制次数 | 平均每秒绘制 | 最慢一帧 |
| --- | ---: | ---: | ---: | ---: |
| 1.0.0 | 21.000 秒 | 520 | 24.8 | 58 毫秒 |
| 1.1.0 | 21.031 秒 | 526 | 25.0 | 54 毫秒 |

这里统计 Lua 端提交画布帧的速度，未测量屏幕实际刷新率或拍摄棱镜成像。
