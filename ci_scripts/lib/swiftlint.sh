#!/usr/bin/env bash

ci_swiftlint_find_binary() {
  local pinned_version=$1
  shift
  local search_root candidate

  for search_root in "$@"; do
    [[ -d "$search_root/artifacts" ]] || continue
    while IFS= read -r candidate; do
      if [[ "$("$candidate" version 2>/dev/null)" == "$pinned_version" ]]; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done < <(find "$search_root/artifacts" -type f \
      -path '*/SwiftLintBinary.artifactbundle/macos/swiftlint' -print | LC_ALL=C sort)
  done
  return 1
}

ci_swiftlint_resolve_binary() {
  local repository_root=$1
  local shared_directory=${CI_SHARED_DIR:-$repository_root/.build/ci/shared}
  local cache_directory=${CI_CACHE_DIR:-${AI_RUN_CACHE_ROOT:-$shared_directory/cache}}
  local source_packages=${CI_SWIFT_PACKAGE_DIR:-$cache_directory/source_packages}
  local derived_data=${CI_DERIVED_DATA_DIR:-$shared_directory/DerivedData}
  local local_home="$shared_directory/home"
  local pinned_version resolve_output status

  if [[ -x "${CI_SWIFTLINT_BIN:-}" ]]; then
    printf '%s\n' "$CI_SWIFTLINT_BIN"
    return 0
  fi

  pinned_version=$(python3 - "$repository_root/CookleLibrary/Package.resolved" <<'PY'
import json
import sys

with open(sys.argv[1]) as lockfile:
    pins = json.load(lockfile)["pins"]
versions = [pin["state"].get("version") for pin in pins if pin["identity"] == "swiftlintplugins"]
if len(versions) != 1 or not versions[0]:
    sys.exit("Expected one SwiftLintPlugins version in CookleLibrary/Package.resolved.")
print(versions[0])
PY
  ) || return 1

  if ci_swiftlint_find_binary "$pinned_version" "$source_packages" "$derived_data/SourcePackages"; then
    return 0
  fi

  mkdir -p "$source_packages" "$derived_data" "$cache_directory/package" \
    "$cache_directory/swiftpm/cache" "$cache_directory/swiftpm/config" "$shared_directory/tmp" \
    "$local_home/Library/Caches" "$local_home/Library/Developer" "$local_home/Library/Logs" || return 1

  echo "Resolving project-managed SwiftLint binary..." >&2
  if resolve_output=$(
    HOME="$local_home" TMPDIR="$shared_directory/tmp" XDG_CACHE_HOME="$cache_directory" \
      SWIFTPM_CACHE_PATH="$cache_directory/swiftpm/cache" SWIFTPM_CONFIG_PATH="$cache_directory/swiftpm/config" \
      xcodebuild -resolvePackageDependencies -onlyUsePackageVersionsFromResolvedFile \
        -project "$repository_root/Cookle.xcodeproj" \
        -clonedSourcePackagesDirPath "$source_packages" -packageCachePath "$cache_directory/package" \
        -skipPackagePluginValidation 2>&1
  ); then
    if ci_swiftlint_find_binary "$pinned_version" "$source_packages" "$derived_data/SourcePackages"; then
      return 0
    fi
    echo "Could not locate SwiftLint $pinned_version after resolving project dependencies." >&2
    return 1
  else
    status=$?
    printf '%s\n' "$resolve_output" >&2
    return "$status"
  fi
}

ci_swiftlint_run() (
  local repository_root=$1 mode=$2
  local swiftlint_binary file file_list
  local -a swift_files=() options

  case "$mode" in
    format) options=(--fix --format) ;;
    lint) options=(--strict) ;;
    *) echo "Unknown SwiftLint mode: $mode" >&2; return 2 ;;
  esac

  file_list=$(mktemp) || return $?
  trap 'rm -f "$file_list"' EXIT
  git ls-files -z -- '*.swift' > "$file_list" || return $?
  while IFS= read -r -d '' file; do
    swift_files+=("$file")
  done < "$file_list"

  if [[ ${#swift_files[@]} -eq 0 ]]; then
    echo "No tracked Swift files found to $mode."
    return 0
  fi

  swiftlint_binary=$(ci_swiftlint_resolve_binary "$repository_root") || return $?
  echo "Running SwiftLint ($mode) on tracked Swift files..."
  "$swiftlint_binary" lint --quiet --no-cache "${options[@]}" "${swift_files[@]}"
)
