# Cookle sample data

The shared definitions live in `CookleLibrary/Sources/SampleData`. The recipe
catalog supplies localized content and stable `SampleRecipeID` values. It also
defines the meal links and photo slots. Localized names and SwiftData identifiers
vary by language and store, so select a canonical recipe with
`CookleSampleStore.recipe(for:)`. Cooking snapshots use a fixture ID for
standalone Watch runs and a persisted recipe ID for sessions started in Cookle.

## Profiles and scenarios

| Profile | Records |
| --- | --- |
| `empty` | An empty store with the current model schema. |
| `ordinary` | Five recipes and ten diary days at eight-day intervals. Each recipe has two optional photo slots with distinct source roles. |
| `longText` | The ordinary records with a long timed step and a multiline note on Carbonara for accessibility and cooking verification. |
| `largeLibrary` | The ordinary records and 500 numbered recipes for browse, search, and scroll checks. Only the five original recipes have photo slots. |

`CookleSampleStore.make(baseDate:profile:calendar:locale:photoData:)` creates and
saves a fresh in-memory store with CloudKit disabled. Tests can pin the language,
date, calendar, and photo bytes. Without a photo map the same recipes have no
photos. The app can fill the slots with generated symbols or the ten files in
`.Resources`. Photo sources and recipe links come from the shared definitions.

For live UI verification, use the Debug capture launch options in the
[release tooling guide](../../Tools/Release/README.md#screenshot-capture-fixtures).
Choose a profile for the data and a screen for the presentation. For example,
use `empty` with `diary` or `search`, `longText` with `cooking`, or
`largeLibrary` with `recipe`. The ordinary profile with the local photo
directory covers photo-rich recipes and the photo gallery. The `dataImport`
screen builds a valid archive from the isolated store, then alters the
Carbonara and newest diary notes to exercise import review.
Capture suppresses tip popovers so device-specific tip history cannot cover the
selected screen.

Capture defaults to 2026-09-14 at 12:00 UTC. An ISO 8601 override lets a run
choose a date suited to a particular calendar or time zone. For comparable
captures, use the same app language, calendar, and time zone, and supply the
same photo files. Sample recipe, diary, and photo dates and their selection
order are derived from the reference date. The Diary list also uses that date
for Today's Table during capture. SwiftData identifiers are allocated
per store, and tag and ingredient inspector timestamps use the insertion time.

## Seed source inventory

| Consumer | Fixture source and boundary |
| --- | --- |
| Cookle SwiftUI previews | `CookleSampleData` and `CookleSampleDataContext` adapt the ordinary or empty store to the preview assembly. The no-photo recipe preview selects Vegetable Soup from the ordinary store with no photo map. The website reference preview adds a single explanatory note and URL to an empty store. |
| Cookle development startup and Debug | First creation of the isolated development database and **Create Preview Diaries** both use the ordinary profile with a local reference date. The [development store guard](debug-capabilities.md) owns emptiness checks, the save, and rollback. |
| Cookle screenshots and UI smoke | `CookleCaptureConfiguration` selects the profile, date, and optional local photo directory. `CookleCaptureScreen` selects the screen and its records. The import-review overlay is specific to the Settings adapter. |
| Watch previews and screenshots | Watch previews use the shared long-text cooking snapshot. Standalone capture uses the selected profile or an explicit companion payload. The Watch target still owns scroll position, timer presentation, and expired or inactive states. |
| Widgets and Live Activity previews | Widget providers load their normal configured data. The Lock Screen preview owns a fixed ActivityKit payload that exercises timer presentation independently of recipe persistence. |
| Ordinary package tests | `CookleSampleStoreTests` and the development seeding tests exercise the shared profile. Other suites keep the minimal records for the behavior under test, such as amount normalization, duplicate days, stale identifiers, sync and timer state, rollback, or photo processing. |
| Archive compatibility and schema research | The hand-authored V1 archive, malformed packages and images, resource-limit probes, historical model declarations, and synthetic future-store fixtures are independent of the ordinary sample catalog. They preserve the input that each compatibility or failure test needs. |
