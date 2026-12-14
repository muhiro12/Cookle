#!/usr/bin/env python3
"""Check Cookle's project-owned package and test boundaries in either format."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import sys

from xcode_project import package_name, read_project, summarize_project


PACKAGE_MINIMUMS = (("MHPlatform", "1.25.0"), ("MHUI", "2.6.0"))


def check_project(path, check):
    packages, targets = summarize_project(read_project(path))
    errors = []
    if check == "swiftlint":
        if not any(package.get("kind") == "remote" and
                   package.get("repository", "").rstrip("/").removesuffix(".git") ==
                   "https://github.com/SimplyDanny/SwiftLintPlugins" for package in packages):
            errors.append("Cookle.xcodeproj must reference the remote SwiftLintPlugins package.")
        return errors
    if check == "test-posture":
        if any(target["name"] == "CookleTests" or target["type"].endswith("unit-test") for target in targets):
            errors.append("Cookle.xcodeproj must not define a unit test target.")
        return errors

    for name, minimum in PACKAGE_MINIMUMS:
        matches = [package for package in packages if package_name(package) == name]
        if len(matches) != 1 or not valid_package(matches[0], name, minimum):
            errors.append(f"{name} must use its remote up-to-next-major-version requirement from {minimum}.")

    for name in ("Cookle", "Widgets", "Watch"):
        matches = [target for target in targets if target["name"] == name]
        if len(matches) != 1:
            errors.append(f"Expected one {name} native target.")
            continue
        target = matches[0]
        all_links = {product["name"] for product in target["members"] + target["frameworks"]} | target["files"]
        if name == "Cookle":
            for product_name, minimum in PACKAGE_MINIMUMS:
                for edge in ("members", "frameworks"):
                    products = [product for product in target[edge] if product["name"] == product_name]
                    if len(products) != 1 or not valid_package(products[0]["package"], product_name, minimum):
                        errors.append(f"Cookle must declare and link the remote {product_name} product in Frameworks.")
            if "MHDesign" in all_links:
                errors.append("Cookle must use MHDesign through the MHUI re-export.")
        elif all_links & {"MHPlatform", "MHUI", "MHDesign"}:
            errors.append(f"{name} must not link MHPlatform, MHUI or MHDesign.")
    share_targets = [target for target in targets if target["name"] == "ShareExtension"]
    for target in share_targets:
        all_links = {product["name"] for product in target["members"] + target["frameworks"]} | target["files"]
        if all_links & {"MHPlatform", "MHAppRuntime", "MHAppRuntimeAds", "MHAppRuntimeDefaults"}:
            errors.append("ShareExtension must link only extension-safe products, without app runtime or ads.")
    return errors


def valid_package(package, name, minimum):
    return (package is not None and package.get("kind") == "remote" and
            package.get("repository", "").rstrip("/").removesuffix(".git") ==
            f"https://github.com/muhiro12/{name}" and
            package.get("version") == {"up-to-next-major-version": minimum})


def check_pins(path):
    pins = json.loads(path.read_text())["pins"]
    errors = []
    for name, minimum in PACKAGE_MINIMUMS:
        states = [pin["state"] for pin in pins if pin["identity"] == name.lower()]
        if len(states) != 1 or "branch" in states[0]:
            errors.append(f"{path} must pin one released version of {name}.")
            continue
        version = states[0].get("version", "")
        lower = tuple(map(int, minimum.split(".")))
        if re.fullmatch(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", version):
            parts = tuple(map(int, version.split(".")))
            if parts[0] == lower[0] and parts >= lower:
                continue
        errors.append(f"{name} must resolve within {minimum}..<{lower[0] + 1}.0.0 in {path}.")
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project")
    parser.add_argument("--check", choices=("packages", "swiftlint", "test-posture"), default="packages")
    parser.add_argument("--resolved", type=Path, help="Also check consumer package pins in this Package.resolved.")
    arguments = parser.parse_args()
    try:
        errors = check_project(arguments.project, arguments.check)
        if arguments.resolved:
            errors.extend(check_pins(arguments.resolved))
    except (OSError, subprocess.CalledProcessError, ValueError, KeyError, TypeError, AttributeError) as error:
        print(f"Cannot inspect Xcode project configuration: {error}", file=sys.stderr)
        return 1
    for error in errors:
        print(error, file=sys.stderr)
    return bool(errors)


if __name__ == "__main__":
    sys.exit(main())
