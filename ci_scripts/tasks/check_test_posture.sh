#!/usr/bin/env bash
set -euo pipefail

script_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_directory/../lib/task_utils.sh"

ci_task_require_no_arguments "$@"
ci_task_enter_repository "${BASH_SOURCE[0]}"

ci_task_require_command "rg" "Install ripgrep so repository rule checks can scan source files."

declare -a errors=()

schemes_directory="Cookle.xcodeproj/xcshareddata/xcschemes"
tests_directory="CookleTests"

if [[ -d "$tests_directory" ]]; then
  errors+=("Repository-owned app test directory must not exist at $tests_directory.")
fi

if ! python3 ci_scripts/lib/check_project_configuration.py Cookle.xcodeproj --check test-posture; then
  errors+=("Cookle.xcodeproj must not define a unit test target.")
fi

if [[ -d "$schemes_directory" ]]; then
  matches=$(ci_task_rg -n 'CookleTests' "$schemes_directory")
  if [[ -n "$matches" ]]; then
    errors+=("Shared Xcode schemes must not reference CookleTests.")
  fi
fi

if [[ ${#errors[@]} -gt 0 ]]; then
  printf 'Cookle test posture guardrail failures:\n' >&2
  for error_message in "${errors[@]}"; do
    printf ' - %s\n' "$error_message" >&2
  done
  exit 1
fi

echo "Cookle test posture guardrails passed."
