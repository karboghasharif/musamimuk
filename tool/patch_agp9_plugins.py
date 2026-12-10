#!/usr/bin/env python3
"""Patch Flutter plugins that still break under AGP 9 + android.builtInKotlin=true."""

from __future__ import annotations

import json
import pathlib
import re
import urllib.parse


def package_android_build_gradle(name: str) -> pathlib.Path | None:
    cfg = json.loads(pathlib.Path(".dart_tool/package_config.json").read_text())
    pkg = next((p for p in cfg["packages"] if p["name"] == name), None)
    if pkg is None:
        print(f"{name}: not in package_config; skip")
        return None
    root = pkg["rootUri"]
    if root.startswith("file:"):
        root_path = pathlib.Path(urllib.parse.unquote(urllib.parse.urlparse(root).path))
    else:
        root_path = (pathlib.Path(".dart_tool") / root).resolve()
    path = root_path / "android" / "build.gradle"
    if not path.is_file():
        print(f"{name}: no android/build.gradle at {path}; skip")
        return None
    return path


def patch_file_picker(path: pathlib.Path) -> None:
    # file_picker may skip kotlin-android when AGP≥9; force-apply so sources compile
    # when a plugin still expects the legacy KGP entrypoint.
    text = path.read_text()
    text2 = re.sub(
        r"if\s*\(\s*!isAgp9OrAbove\s*\)\s*\{\s*apply plugin:\s*'org\.jetbrains\.kotlin\.android'\s*\}",
        "apply plugin: 'org.jetbrains.kotlin.android'",
        text,
        count=1,
        flags=re.S,
    )
    if text2 == text and "apply plugin: 'org.jetbrains.kotlin.android'" not in text:
        text2 = text.replace(
            "apply plugin: 'com.android.library'",
            "apply plugin: 'com.android.library'\napply plugin: 'org.jetbrains.kotlin.android'",
            1,
        )
    text2 = re.sub(
        r"if\s*\(\s*!isAgp9OrAbove\s*\)\s*\{\s*kotlinOptions\s*\{",
        "kotlinOptions {",
        text2,
        count=1,
        flags=re.S,
    )
    text2 = re.sub(
        r"(kotlinOptions\s*\{[^}]*\})\s*\}",
        r"\1",
        text2,
        count=1,
        flags=re.S,
    )
    if text2 != text:
        path.write_text(text2)
        print(f"patched file_picker {path}")
    else:
        print(f"file_picker already OK: {path}")


def patch_in_app_review(path: pathlib.Path) -> None:
    # in_app_review 2.0.12 still applies kotlin-android; AGP 9 + builtInKotlin rejects that.
    text = path.read_text()
    text2 = text
    text2 = re.sub(
        r'\n?apply plugin:\s*"kotlin-android"\n?',
        "\n",
        text2,
        count=1,
    )
    text2 = re.sub(
        r"\n?apply plugin:\s*'kotlin-android'\n?",
        "\n",
        text2,
        count=1,
    )
    text2 = re.sub(
        r"\n\s*kotlinOptions\s*\{[^}]*\}\n",
        "\n",
        text2,
        count=1,
        flags=re.S,
    )
    text2 = re.sub(
        r'\n\s*classpath\("org\.jetbrains\.kotlin:kotlin-gradle-plugin:[^"]+"\)\n',
        "\n",
        text2,
        count=1,
    )
    text2 = re.sub(
        r"\n\s*ext\.kotlin_version\s*=\s*\"[^\"]+\"\n",
        "\n",
        text2,
        count=1,
    )
    if text2 != text:
        path.write_text(text2)
        print(f"patched in_app_review {path}")
    else:
        print(f"in_app_review already OK: {path}")


def main() -> None:
    fp = package_android_build_gradle("file_picker")
    if fp is not None:
        patch_file_picker(fp)

    iar = package_android_build_gradle("in_app_review")
    if iar is not None:
        patch_in_app_review(iar)


if __name__ == "__main__":
    main()
