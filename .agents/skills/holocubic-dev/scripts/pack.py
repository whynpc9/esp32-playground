#!/usr/bin/env python3
"""Validate a HoloCubic project and build an SD-card ZIP without device access."""
import argparse
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile


def pack(project: Path) -> Path:
    package = project / "package"
    if package.is_symlink() or not package.is_dir():
        raise ValueError("Expected an application directory containing package/")

    files = {}
    for path in sorted(package.rglob("*")):
        relative = path.relative_to(package)
        if any(part.startswith(".") for part in relative.parts):
            continue
        if path.is_symlink() or "\\" in relative.as_posix():
            raise ValueError(f"Unsupported package path: {relative}")
        if path.is_file():
            files[relative.as_posix()] = path

    if "app.info" not in files:
        raise ValueError("Missing package/app.info")
    metadata = {}
    for line in files["app.info"].read_text(encoding="utf-8-sig").splitlines():
        key, sep, value = line.partition("=")
        if sep:
            metadata[key.strip()] = value.strip()
    if not metadata.get("name"):
        raise ValueError("Missing name in app.info")
    for field in ("entry", "icon"):
        if field == "icon" and not metadata.get(field):
            continue
        target = metadata.get(field, "")
        if target not in files or not files[target].stat().st_size:
            raise ValueError(f"Missing or empty {field} file: {target!r}")

    version = metadata.get("version", "")
    if "/" in version or "\\" in version:
        raise ValueError("Invalid version in app.info")
    filename = project.name + (f"-{version}" if version else "") + ".zip"
    output = project / "build" / filename
    output.parent.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temp:
        archive = Path(temp) / filename
        with ZipFile(archive, "w", compression=ZIP_DEFLATED) as zipped:
            for relative, path in files.items():
                zipped.write(path, f"{project.name}/{relative}")
        archive.replace(output)
    return output


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path, help="Project directory containing package/")
    args = parser.parse_args()
    try:
        print(pack(args.project.resolve()))
    except (ValueError, OSError) as error:
        parser.error(str(error))
