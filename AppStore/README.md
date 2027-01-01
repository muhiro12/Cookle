# Cookle release operations

Install the [shared Apogee CLI][cli] once with SwiftPM. These instructions
use Apogee 1.10.0. The app does not pin or build the tool. Run CLI commands
from the repository root so Apogee loads [apogee.json](../apogee.json).
Check the target before each operation.

[cli]: https://github.com/muhiro12/Apogee/blob/1.10.0/README.md#shared-cli
[mcp]: https://github.com/muhiro12/Apogee/blob/1.10.0/docs/mcp.md

Xcode Cloud remains responsible for formal builds, tests, and archives.
A successful release-tool command does not qualify the app for distribution.

## Setup

Run from the repository root using the selected Xcode toolchain:

```sh
xcode-select -p
xcodebuild -version
apogee --version
apogee doctor
apogee --help
```

### Shared MCP server

A trusted client can use the same executable via [Apogee MCP][mcp].
Register it once per client with `apogee mcp`. The shared server ignores
the working directory. For remote calls, pass only the root configuration's
`appID` as `app_id`, plus `platform` and `version` for version operations.
Use absolute file paths. For example, pass the specific
`AppStore/Metadata/<version>` directory as `metadata_path`.

Check `release-status` and `read-metadata` before planning metadata updates.
Omit `apply` for a dry run. Remote writes require a server started with
`--allow-apply` and an explicit `apply: true` after reviewing the plan.
Read back the changed metadata and repeat its dry run. For a new version,
verify the release policy with `release-status`. Repeating `create-version`
fails even in a dry run. Review submission requires separate approval.

## Prepare and validate metadata

Keep version-specific inputs in ignored `AppStore/Metadata/`, or another private
directory. Use actual App Store Connect locale identifiers, not Xcode language
codes. Confirm the selected version's locales before any remote write.

For example, a metadata directory can contain:

```text
<version>/
  en-US/release_notes.txt
  es-ES/release_notes.txt
  fr-FR/release_notes.txt
  ja/release_notes.txt
  zh-Hans/release_notes.txt
```

Validate the intended input before configuring credentials:

```sh
export RELEASE_METADATA_PATH="/absolute/private/path/to/intended-version"
apogee validate-metadata \
  --metadata-path "$RELEASE_METADATA_PATH" --release-notes-only
```

Validation checks local UTF-8 files and safe paths without credentials or App
Store Connect requests. It does not establish
Apple's locale support, field length limits, account permissions, or editability.
Omit files for unchanged fields; an empty file requests clearing that field.
Do not use temporary text or an invented version for a remote rehearsal.

## Authentication and read-only status

Apogee uses an App Store Connect team API key. Store its private key outside
the repository with owner-only access. Configure the execution shell locally:

```sh
export ASC_KEY_ID="YOUR_TEAM_KEY_ID"
export ASC_ISSUER_ID="YOUR_TEAM_ISSUER_ID"
export ASC_PRIVATE_KEY_PATH="/absolute/private/path/to/AuthKey_YOUR_TEAM_KEY_ID.p8"
```

Apogee does not load `.env` files automatically. A nonempty
`ASC_PRIVATE_KEY_BASE64` overrides `ASC_PRIVATE_KEY_PATH`. Keep credentials,
tokens, account output, and unpublished metadata out of Git and public issues.
The configured app ID selects Cookle; it does not restrict the key's permissions.
See [Apple's API key setup][api-keys].

Read an explicitly selected existing version:

```sh
export RELEASE_VERSION="ACTUAL_EXISTING_VERSION"
apogee release-status \
  --platform IOS --version "$RELEASE_VERSION"
```

Confirm the version, attached build, review state, and release timing against
App Store Connect. Read-only status does not prove write access.

## Reuse or create the target version

If the target version already exists, reuse it and preserve its configured
release method and any scheduled date while updating notes or selecting a build.

If the target version is absent, run `release-status` for Cookle's most
recently released iOS version. Pass its release method explicitly when creating
the new version. Apogee defaults to manual release when the flag is omitted.

| Previous release method | Arguments for the new version |
| --- | --- |
| Manual | `--release-type MANUAL` |
| Automatic after approval | `--release-type AFTER_APPROVAL` |
| Scheduled | `--release-type SCHEDULED --earliest-release-date "$RELEASE_DATE"` |

For scheduled release, ask the owner for the new date, time, and time zone.
Set `RELEASE_DATE` to that future timestamp in ISO 8601 format with its UTC
offset. For example, if the previous release was automatic after approval,
inspect the creation plan with:

```sh
export RELEASE_VERSION="ACTUAL_NEW_VERSION"
apogee create-version \
  --platform IOS --version "$RELEASE_VERSION" \
  --release-type AFTER_APPROVAL --dry-run
```

Once version preparation is approved, repeat the reviewed command with
`--apply` in place of `--dry-run`. Read back the new version's release method
and any scheduled date. If creation times out or verification fails, check
`release-status` for the target version before retrying.

Before changing metadata, save a fresh read-only snapshot to a new private file:

```sh
export RELEASE_SNAPSHOT_PATH="/absolute/private/path/to/metadata-snapshot.json"
apogee read-metadata \
  --platform IOS --version "$RELEASE_VERSION" \
  --save-to "$RELEASE_SNAPSHOT_PATH"
```

Apogee never overwrites an existing snapshot path. The snapshot contains full
localized metadata and App Store resource identifiers, so keep it out of Git,
logs, and public issues.

## Review and apply release notes

Select the actual editable version and complete localized text. Preserve the
current remote values with `read-metadata`, then inspect the diff:

```sh
apogee update-release-notes \
  --platform IOS --version "$RELEASE_VERSION" \
  --metadata-path "$RELEASE_METADATA_PATH" --dry-run
```

For the approved operation, replace `--dry-run` with `--apply`. Read back every
selected field, then rerun the same dry-run and confirm no remaining changes.
Do not overwrite unrelated fields or locales. Keep raw plans in ignored
`AppStore/Plans/` or other private storage.

Commands that render status or plans also accept `--output json`. JSON is
written only after a successful operation; failures stay on standard error with
a nonzero exit status. Check the exit status, `schemaVersion`, result kind,
command, mode, and target before consuming it. An apply can fail after a remote
write, so empty standard output is never evidence that nothing changed.

## Select the build for review

1. Review the changes and release risks from the last public release through
   the exact candidate commit on `develop`, including the
   [compatibility review](#compatibility-review). After an authorized push,
   confirm that remote `develop` points to the recorded candidate SHA.
2. Reuse an Xcode Cloud build for that SHA if available, or start one for it.
   Confirm that tests and the signed archive succeeded and that App Store
   Connect offers the resulting build for the target version.
3. Attach that build to the target version. Read back the version, build
   number, release method, any scheduled date, and review state. Record them
   alongside the candidate SHA and Cloud build.
4. If the candidate changes, review the updated release diff and risks,
   refresh localized notes as needed, and repeat the build checks and
   selection for the new SHA.

Submit for review only after a separate decision. Record the Cloud toolchain,
TestFlight checks, metadata, and remaining product gates before submission.

## Compatibility review

Start from the actual published source tag and the recorded candidate SHA. Use
the full release diff and highlight changes that affect existing records,
exports, saved Shortcuts, preferences, or links. Set `released` and
`candidate` to those revisions before inspecting these contract paths:

```sh
git diff --name-status "$released" "$candidate" -- \
  ':(glob)**/Intents/**' \
  CookleLibrary/Sources/Persistence/ \
  CookleLibrary/Sources/Preferences/ \
  CookleLibrary/Sources/Navigation/ \
  CookleLibrary/Sources/DataManagement/
```

Paths below are relative to `CookleLibrary/Sources/` unless stated otherwise.

| Contract | Review first |
| --- | --- |
| Saved Shortcuts and App Intents | App and feature `Intents/` directories in app and Widget targets: identifiers, parameters, results, and effects. |
| Existing stores | `Persistence/CookleSchemaV*.swift`, `CookleMigrationPlan.swift`, container setup, and migration code. |
| Saved settings | `Preferences/`: keys, descriptors, domains, defaults, migration, and sync choices. |
| Existing links | `Navigation/`: route encoding, parsing, execution, and persisted model identity. |
| Portable files | `DataManagement/`: distinguish file representation, transfer decisions, and other maintenance as described below. |

Within `DataManagement/`, consider these responsibilities separately:

- **Format and supported readers:** `CookleDataArchive*` package, manifest,
  schema/version and scope definitions, codecs, resource checks, and validation,
  plus `CookleRecordsDocument.swift`. Check older files as well as new output.
- **Transfer decisions:** `CookleDataImport*`, `CookleDataReplacement*`,
  archive service restore/export implementations, and
  `DataMaintenanceOperations.swift`. Review matching, reviewed selections,
  replacement, diary references, and photo bytes, source, display order, and
  unlinked assets. Records-only transfers must be reviewed separately from
  complete backups, especially for existing photo placements.
- **Other maintenance and diagnostics:** for example,
  `DiagnosticRecordCounts.swift`, `DiagnosticOperations.swift`, and
  `DevelopmentSampleOperations.swift`. A read-only count or diagnostic
  presentation change need not be treated as a file format decision. Review
  shared call sites and persisted effects before excluding a change.

For evidence, inspect the relevant tests below `CookleLibrary/Tests/Default/`,
including `DataManagement/ReleasedExportImportTests.swift`,
`DataManagement/ArchivePhotoFidelityTests.swift`,
`DataManagement/DiaryRecipeImportIdentityTests.swift`, the
`Fixtures/Cookle-4.2.cookle` archive, and applicable persistence, preference,
and navigation tests. Inspect the full diff for changes outside these paths,
such as shared Recipe and Diary mutation behavior, model fields, external
dependency updates, App Entities, and app or extension route handling.

The published `4.4` to `4.5` diff, for example, leaves the package manifest
type unchanged but changes photo preservation for records-only imports and
diary review/application. It adds released-file and matching tests. In the
`4.3` to `4.4` diff, the new diagnostic count helper can be examined apart
from the added development sample insertion operation and preference changes.

Record affected contracts, consequences for existing data and saved workflows,
relevant verification, and remaining gaps in the release review. A successful
decode or unchanged manifest does not by itself establish semantic fidelity.
Unchanged paths do not establish compatibility outside the inventory.

## Other release operations

Treat screenshot updates and version-setting writes as separate release
decisions. Follow Apogee's dry-run, private recovery, and read-back requirements
before applying them. Apogee uses Apple's App Asset Library for production
screenshots, including `IPHONE_DUO`. Use Asset Library display classes instead
of legacy `APP_*` directory names; Apple's current specifications determine
accepted dimensions and placement groups.

Start with a fresh private recovery directory. Its `asset-library-state.json`
retains asset and placement identities and order; it neither resumes legacy
`state.json` recovery nor exports original image bytes. Keep the exact source
images separately. New images must finish processing before obsolete placements
are removed. Verification checks image specifications, byte counts, readiness,
identities, and order; local SHA-256 reference names are not server-verified
content checksums.

Add `--progress` to `update-screenshots` when observing a long upload: stage
progress goes to stderr and final JSON remains on stdout. Progress alone does
not establish successful completion or remote verification.
`build-feedback --export-path` downloads tester crash logs and screenshots,
which can contain personal data; write them to a private owner-only directory
outside the repository and delete them after review. Earlier exports survive
a later export failure, and existing files are never overwritten; select a
fresh private destination for each export. Apogee does not manage Xcode Cloud
workflows.

After release, review availability, crash/sync reports, and user feedback for
the selected version. Pause a phased release where appropriate and prepare a
corrective release if needed. Do not assume that a previous binary can read a
newer SwiftData schema.

## Screenshot capture fixtures

Debug builds can open production screens with isolated sample content by setting
`COOKLE_CAPTURE_MODE=1`. The capture assembly uses an in-memory store, disables
CloudKit, Watch synchronization, and runtime service
startup, and loads the shared localized fixtures. See the
[sample data guide](../Designs/Architecture/sample-data.md) for the profiles
and their supported scenarios.

Capture starts with a fresh preference domain for sorting, drafts, and recipe
history. Normal startup preference migration, logging history, and TipKit setup
are skipped. Real notification delivery is reserved for explicitly opted-in
QA runs. Suggestion delivery and Watch synchronization keep
their dedicated state for cold launches during those runs.

- `COOKLE_CAPTURE_PHOTO_DIRECTORY`: absolute path to the repository's `.Resources`
  directory, containing the sample cooking photos.
- `COOKLE_CAPTURE_BASE_DATE`: ISO 8601 reference date for sample records.
  Defaults to `2026-09-14T12:00:00Z`.
- `COOKLE_CAPTURE_PROFILE`: `ordinary` (default), `empty`, `longText`, or
  `largeLibrary`. The legacy `COOKLE_CAPTURE_EMPTY_STORE=1` selects `empty`.
- `COOKLE_CAPTURE_SCREEN`: `diary`, `diaryDetail`, `diaryDetailWithRecipe`,
  `recipe`, `recipeDetail`, `recipeForm`, `photo`, `search`, or
  `dataImport`. `diaryDetail` selects only the diary, so a compact iPhone layout shows the diary entry;
  `diaryDetailWithRecipe` also selects a recipe for the iPad three-column layout.
  `recipeForm` opens the recipe edit sheet over the recipe detail.

Watch capture uses the same `COOKLE_CAPTURE_MODE=1` switch. The recent
recipe list contains the primary localized recipe for the selected profile.
Choose `longText` to exercise scrolling or `empty` for the empty state.

Use a dedicated Simulator. Set its system language and region as well as the
app language; iPad status-bar dates follow the system settings. With `simctl`,
prefix these environment variables with `SIMCTL_CHILD_` when launching the app.
Inspect every original-resolution capture before creating opaque upload files.
Keep captures, manifests, and recovery originals in private storage. Capture
fixtures do not qualify navigation, purchases, synchronization, or distribution.

## Remaining qualification

After updating Apogee, validate the local inputs and compare release status,
the metadata snapshot and a fresh dry run with the intended target. These
checks do not establish write access or qualify a full release rehearsal.
See [Cookle #125][release-issue] for the original adoption scope.

[api-keys]: https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/
[release-issue]: https://github.com/muhiro12/Cookle/issues/125
