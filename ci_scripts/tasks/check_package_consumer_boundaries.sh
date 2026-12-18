#!/usr/bin/env bash
set -euo pipefail

script_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_directory/../lib/task_utils.sh"

ci_task_require_no_arguments "$@"
ci_task_enter_repository "${BASH_SOURCE[0]}"

ci_task_require_command "rg" "Install ripgrep so repository rule checks can scan source files."

package_manifest="CookleLibrary/Package.swift"
package_resolved="CookleLibrary/Package.resolved"
presentation_import_pattern='^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|package|private|fileprivate)\s+)?import\s+(?:(?:struct|class|enum|protocol|func|var|let|typealias)\s+)?(?:MHUI|MHDesign)(?:\.|\s|$)'

declare -a errors=()

mhplatform_manifest_block=$(
  awk '
    /url: "https:\/\/github.com\/muhiro12\/MHPlatform(\.git)?"/ {
      in_block = 1
    }
    in_block {
      print
    }
    in_block && /\)/ {
      exit
    }
  ' "$package_manifest"
)

if [[ -z "$mhplatform_manifest_block" ]]; then
  errors+=("MHPlatform remote dependency was not found in $package_manifest.")
else
  if grep -Eq 'path:\s*"[^"]*MHPlatform' <<<"$mhplatform_manifest_block"; then
    errors+=("MHPlatform must not use a local path dependency in $package_manifest.")
  fi

  if grep -Eq 'branch:\s*"' <<<"$mhplatform_manifest_block"; then
    errors+=("MHPlatform must not follow a floating branch in $package_manifest.")
  fi

  if ! grep -Eq '^\s*"1\.25\.0"\s*\.\.<\s*"2\.0\.0"' <<<"$mhplatform_manifest_block"; then
    errors+=("Cookle keeps MHPlatform on the 1.25.0..<2.0.0 version range in $package_manifest.")
  fi
fi

if ! python3 ci_scripts/lib/check_project_configuration.py Cookle.xcodeproj --resolved "$package_resolved"; then
  errors+=("Project package requirements and target linkage must follow the consumer contract.")
fi

matches=$(ci_task_rg -nP "$presentation_import_pattern" \
  Cookle/Sources/App/Intents Cookle/Sources/Features/*/Intents)
if [[ -n "$matches" ]]; then
  errors+=("App Intent implementations must not import MHUI or MHDesign.")
fi

matches=$(ci_task_rg -nP '^\s*(?:@preconcurrency\s+)?import\s+MHPlatform\s*$' CookleLibrary/Sources CookleLibrary/Tests Widgets Watch Shared ShareExtension/Sources)
if [[ -n "$matches" ]]; then
  errors+=("CookleLibrary and extension-safe targets must not import the full MHPlatform umbrella.")
fi

matches=$(ci_task_rg -n 'name:\s*"MHPlatform",\s*package:\s*"MHPlatform"' "$package_manifest")
if [[ -n "$matches" ]]; then
  errors+=("CookleLibrary must not depend on the full MHPlatform umbrella.")
fi

matches=$(ci_task_rg -nP "$presentation_import_pattern" CookleLibrary/Sources CookleLibrary/Tests)
if [[ -n "$matches" ]]; then
  errors+=("CookleLibrary must not import MHUI or MHDesign.")
fi

matches=$(ci_task_rg -nP '^\s*(?:@preconcurrency\s+)?import\s+(?:SwiftUI|UIKit|AppKit|WatchKit)\s*$' CookleLibrary/Sources CookleLibrary/Tests)
if [[ -n "$matches" ]]; then
  errors+=("CookleLibrary Sources and Tests must stay presentation-free and must not import SwiftUI, UIKit, AppKit, or WatchKit.")
fi

matches=$(ci_task_rg -n 'url:\s*"https://github.com/muhiro12/MHUI"|name:\s*"MHUI"|name:\s*"MHDesign"' "$package_manifest")
if [[ -n "$matches" ]]; then
  errors+=("CookleLibrary must not depend on MHUI or MHDesign.")
fi

matches=$(ci_task_rg -nP "$presentation_import_pattern" Widgets Watch)
if [[ -n "$matches" ]]; then
  errors+=("Widgets and Watch remain free of MHUI/MHDesign imports under ADR 0010.")
fi

if [[ ${#errors[@]} -gt 0 ]]; then
  printf 'Cookle package consumer boundary guardrail failures:\n' >&2
  for error_message in "${errors[@]}"; do
    printf ' - %s\n' "$error_message" >&2
  done
  exit 1
fi

echo "Cookle package consumer boundary guardrails passed."
