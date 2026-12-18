#!/usr/bin/env bash
set -euo pipefail

script_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_directory/../lib/task_utils.sh"

if [[ $# -ne 2 || $1 != "--profile" || ( $2 != "swiftlint" && $2 != "rules" ) ]]; then
  echo "Usage: bash ci_scripts/tasks/check_environment.sh --profile <swiftlint|rules>" >&2
  exit 2
fi

profile=$2
ci_task_enter_repository "${BASH_SOURCE[0]}"
failures=()

check_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    failures+=("Missing command: $1. $2")
  fi
}

check_command xcodebuild "Install Xcode and ensure xcodebuild is on PATH."
check_command plutil "Run repository checks on macOS with Apple's property-list tools."
check_command python3 "Install the Xcode command-line tools with Python 3 support."
if [[ $profile == rules ]]; then
  check_command rg "Install ripgrep so repository rule checks can scan source files."
fi

if command -v python3 >/dev/null && command -v plutil >/dev/null; then
  if ! python3 ci_scripts/lib/check_project_configuration.py Cookle.xcodeproj --check swiftlint; then
    failures+=("Restore the remote SwiftLintPlugins dependency in Cookle.xcodeproj.")
  fi
fi

if [[ ${#failures[@]} -ne 0 ]]; then
  echo "Environment check failed for profile '$profile'." >&2
  printf -- '- %s\n' "${failures[@]}" >&2
  exit 1
fi

echo "Environment check passed for profile '$profile'."
