#!/usr/bin/env bash
set -euo pipefail

script_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_directory/../lib/task_utils.sh"

ci_task_require_no_arguments "$@"
ci_task_enter_repository "${BASH_SOURCE[0]}"
internal_collaborator_pattern='(RecipeService|RecipeFormService|RecipeTopReturnTargetService|DailyRecipeSuggestionService|RecipeBlurbService|RecipeImageConceptService|DiaryService|DiaryTopSuggestionService|TagService|PhotoService|DataResetService|CookleDataArchiveService|DetachedObjectCleanupService)'

collaborator_matches=$(ci_task_rg --line-number -g '*.swift' "\b${internal_collaborator_pattern}\b" \
  Cookle/Sources Widgets/Sources Watch/Sources Shared ShareExtension/Sources)

if [[ -n "$collaborator_matches" ]]; then
  echo "Operations boundary check failed." >&2
  echo "Delivery surfaces must call public *Operations facades instead of internal library collaborators:" >&2
  echo "$collaborator_matches" >&2
  exit 1
fi

echo "Operations boundary check passed."
