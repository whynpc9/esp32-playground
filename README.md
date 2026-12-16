# ESP32 Playground

一个收集 ESP32 小制作的 monorepo。每个项目面向一款设备，完成一个具体应用。
同一款设备可以有多个独立固件，各自维护依赖、硬件配置和接线说明。

- [projects/](projects/) 按 `<设备>/<应用>/` 组织实机项目。
- [templates/platformio-arduino/](templates/platformio-arduino/) 是可以独立编译的串口示例，默认开发板为 `esp32dev`。
- [scripts/new_project.py](scripts/new_project.py) 从模板生成新项目，不覆盖已有目录。
- 使用 Cubic Control 的 HoloCubic 可直接运行 SD 卡上的 Lua 应用。用 [`$holocubic-dev`](.agents/skills/holocubic-dev/SKILL.md) 开发、打包和验证，实机项目见[设备列表](projects/README.md)。

## 准备 PlatformIO 开发环境

已安装 PlatformIO Core 时可以直接使用 `pio`。也可以在仓库根目录创建虚拟环境，CI 使用 Python 3.12。

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
pio run -d templates/platformio-arduino
```

首次构建会下载工具链，无需连接开发板。

## 新建应用

例如，给一块 ESP32 Dev Module 创建串口计时器。在仓库根目录执行以下命令。

```sh
python3 scripts/new_project.py esp32-devkit serial-timer --board esp32dev
cd projects/esp32-devkit/serial-timer
pio run
```

前两个参数是设备名和应用名，使用小写字母、数字和连字符。`--board` 需要填写实际开发板的 PlatformIO ID，可通过 `pio boards espressif32` 查询。生成后，修改 `src/main.cpp` 实现功能，在 `platformio.ini` 中维护依赖，并更新项目 README。

## 烧录与验证

确认板型和串口后，在应用目录中执行以下命令。连接多块板时，用 `--upload-port` 和 `--port` 分别指定烧录和监听端口。

```sh
pio device list
pio run -t upload
pio device monitor
```

初始固件每秒输出一行 `uptime_ms=...`，串口波特率为 115200。

## 提交前

- Wi-Fi 密码和令牌放在项目本地的 `include/secrets.h` 中。需要共享配置格式时，提交只含占位值的 `include/secrets.example.h`。
- 推送到 `main` 或提交 PR 时，GitHub Actions 会编译模板和 `projects/*/*/platformio.ini` 对应的工程。实机验证结果记录在各项目 README 中。
