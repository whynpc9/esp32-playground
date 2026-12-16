---
name: holocubic-dev
description: 为运行 ClocTeck Cubic Control 的 HoloCubic（也称 Holocubit、Holocubig）开发、调试、打包和部署 Lua/LVGL 应用。适用于 SD 卡应用、DevTools、DevRun、启动器重扫及实机验证。仅有同名硬件、使用其他固件时先确认运行环境。
---

# HoloCubic 应用开发

## 选择开发路径

- 看到 Cubic Control 的 `/main`、设备应用列表和 `/sd/apps` 结构时，优先沿用现有 Lua 运行时。应用开发通常无需 PlatformIO、串口烧录、重配 Wi-Fi 或升级固件。
- 先区分独立前台应用、临时 DevRun 试验与后台 service。前台应用用独立 ID，保留系统启动器和其他应用。只有确实需要常驻时再查 service 的权限、资源所有权和退出规则。
- 以目标设备上的 `app.info`、同类应用源码及实际返回为准。按需核对官方 [包规范](https://github.com/clocteck/holocubic-apps#readme)、[Lua API](https://github.com/clocteck/holocubic-apps/blob/main/README_LUA.md) 和 [LVGL 绑定](https://github.com/clocteck/holocubic-apps/blob/main/README_LVGL.md)。版本差异可能影响函数和路由。若用户指定 QQ 群资料，可在 `holocubic交流群` 的「说明书」「apps」「原理图，固件等」里查找，先核对账号昵称。第三方包只作参考，不直接运行或发布。

## 组织应用

在 esp32-playground 中用 `projects/holocubic/<id>/` 存放工程。新 ID 宜用小写字母、数字和连字符。已有目录的大小写保持原样。将运行时文件放在 `package/`，预览脚本和使用说明放在上一级，生成物放在 `build/`。

`package/app.info` 是逐行的键值文本。以下为独立应用示例。没有图标时省去 `icon`，有图标时可用已验证的 128 × 128 RGBA PNG。启动器会缩小图标，优先考虑小尺寸辨识度。

```ini
name = Desk Clock
name_zh = 桌面时钟
entry = main.lua
icon = main.png
version = 1.0.0
kind = app
category = clock
catalog_scope = community
```

应用 ID 来自安装目录名，和显示名可能不同。多文件应用可从 `app.current().entry` 推导资源目录。上传后应直接得到 `/sd/apps/<id>/app.info` 和入口文件。不要多套一层 `package/`。

## 运行与验证

- 前台界面以 `lv_scr_act()` 取根对象。已验证的屏幕是 320 × 240。静态文字、列表等用 LVGL 控件，连续绘制可复用一块 `lv_canvas_create(root, 320, 240, LV_IMG_CF_TRUE_COLOR)`。光学投影内容宜在黑底上检查对比度和边缘裁切。
- 每帧将绘制放在配对的 `lv_canvas_frame_begin(canvas)` 和 `lv_canvas_frame_end(canvas)` 中。整帧重画时用 `lv_canvas_fill_bg(canvas, 0, 255)` 清底，或直接绘制覆盖全屏的不透明背景。用整数坐标，避免每帧创建控件和大量临时表。
- 有静态背景、重复的像素动画、掉帧或需要回读画面时，参阅[画布缓存、计时与画面验证](references/canvas.md)。在目标固件上分开验证画布格式、快照和 PNG 导出能力。
- 周期工作用 `tmr.create()` 与 `timer:alarm(interval_ms, tmr.ALARM_AUTO, callback)`。需要平滑运动时用 `(millis() - last) & 0xffffffff` 计算时间差，按场景处理长暂停。40 ms 可作为动画的起测间隔。定时周期不能保证帧率。
- 保留应用自己的实例引用。重载前停止旧实例，把幂等清理函数暴露为 `stop` 和 `shutdown`。停止并注销定时器，释放自己注册的按键、事件、文件和路由。不要清理其他应用的资源。
- 离线可用 Lupa 的 `lua53` 运行同一份入口，按实际调用模拟固件函数。画布应用可用 Pillow 接收绘制指令。用固定输入测试首屏、长时间运行、计时回绕、退出和重入。交互应用应触发已注册的按键回调并检查可见反馈，重载后检查旧实例的 `stop()` 不会注销新实例的资源。
- 打包前检查 `package/` 只含可分发文件。运行本技能内的 [scripts/pack.py](scripts/pack.py)，参数为应用工程目录。脚本使用 Python 3 标准库，检查入口和可选图标，输出单个应用目录的 ZIP，不连接设备。

```sh
python3 .agents/skills/holocubic-dev/scripts/pack.py projects/holocubic/desk-clock
```

需要联网检查、安装、更新、处理 `app not found`、测量性能或回退时，读取[设备操作与验证](references/device.md)。仅做本地开发时无需操作设备。交付时分开说明本地验证、文件回读、设备运行状态和实际观感，各自报告已取得的证据。
