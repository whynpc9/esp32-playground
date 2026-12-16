"""Create an independent PlatformIO project for one device and application."""

import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "templates" / "platformio-arduino"


def slug(value):
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", value):
        raise argparse.ArgumentTypeError("请使用小写字母、数字和连字符，例如 desk-clock")
    return value


def main():
    parser = argparse.ArgumentParser(description="从 Arduino 模板创建 ESP32 项目")
    parser.add_argument("device", type=slug, help="设备型号或名称")
    parser.add_argument("app", type=slug, help="应用名称")
    parser.add_argument("--board", required=True, help="PlatformIO board ID")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", args.board):
        parser.error("无效的 board ID")

    target = ROOT / "projects" / args.device / args.app
    # Copy only source files, even if the template has been built locally.
    config = (TEMPLATE / "platformio.ini").read_text(encoding="utf-8")
    config, count = re.subn(r"(?m)^board *= *.+$", f"board = {args.board}", config)
    if count != 1:
        parser.error("模板必须包含一个 board 配置项")
    readme = (TEMPLATE / "README.md.in").read_text(encoding="utf-8").format(**vars(args))
    source = (TEMPLATE / "src/main.cpp").read_bytes()

    try:
        target.mkdir(parents=True)
    except FileExistsError:
        parser.error(f"项目已存在，未覆盖 {target.relative_to(ROOT)}")

    (target / "src").mkdir()
    (target / "src/main.cpp").write_bytes(source)
    (target / "platformio.ini").write_text(config, encoding="utf-8")
    (target / "README.md").write_text(readme, encoding="utf-8")
    print(f"已创建 {target.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
