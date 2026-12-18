#!/usr/bin/env bash
set -euo pipefail

script_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_directory/../lib/task_utils.sh"

ci_task_require_no_arguments "$@"
ci_task_enter_repository "${BASH_SOURCE[0]}"

ci_task_require_command "rg" "Install ripgrep so repository rule checks can scan source files."

matches=$(
  ci_task_rg --line-number \
    --glob 'Cookle/Sources/**/Models/*.swift' \
    --glob 'Widgets/Sources/**/Models/*.swift' \
    --glob 'Watch/Sources/**/Models/*.swift' \
    '@ViewBuilder|: View\b|: LabelStyle\b' \
    Cookle/Sources Widgets/Sources Watch/Sources
)

if [[ -n "$matches" ]]; then
  echo "Models directory consistency check failed." >&2
  echo "Move View-related code out of */Sources/**/Models/." >&2
  echo "$matches" >&2
  exit 1
fi

echo "Models directory consistency check passed."
