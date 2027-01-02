# Debug capabilities

Settings > Advanced > Debug is available in every build. It does not depend on a
saved preference, a secret command, or a gesture. Advanced keeps the infrequent
entry below ordinary settings; closing Debug returns to Advanced, and Back
returns to Settings. Existing data-management confirmations and subscription
rules remain in their current settings flows.

## Distributed builds

Release, TestFlight, and App Store builds expose read-only status:

- App version and build number.
- Whether the current model container has iCloud enabled.
- The runtime's subscription state, including an unconfirmed state.
- Saved counts for all eight model types, including structural records.

Counts come from an independent read context. Reading status neither saves nor
rolls back pending edits. Counts describe this device's saved records, not
CloudKit convergence. Failures show a generic status-read error; record contents,
identifiers, filesystem paths, and raw error messages are not displayed.

Settings > Advanced > Debug > Diagnostics and the startup recovery screen
offer the same support report. The in-app Diagnostic Mode switch uses
MHPlatform's standard preference and is off by default.
Warnings and Settings milestones are retained in both modes. Enabling the
switch includes subsequent debug events and the horizontal size class of the
presented Settings sheet when available. Each Settings milestone records the
mode at the time it occurred.

The report shows the previous and current sessions and any retained MetricKit
crash or hang diagnostics. Cookle filters application events to approved
technical fields before distribution logging. Sharing exports the text the
user reviewed. See the [TestFlight diagnostic steps](../../README.md#investigating-settings-hangs-on-a-test-device).

The raw log console, editable model inspectors, direct inspector deletion,
subscription/ad previews, sample insertion, and TipKit test controls are compiled
only with `DEBUG`. The old recipe-name unlock and debug preference are removed.
The ordinary Show tips again action remains available in Settings.

## Development builds

**Cookle Debug** installs alongside Cookle. The app, Widgets, and Share
Extension use the default SwiftData store in `group.com.muhiro12.Cookle.Debug`.
Each target declares just this group. Missing group access fails startup.
The app does not relocate old files, read the previous sandbox's development
store, or open a production store. Standard preferences follow the app ID;
shared preferences use the matching group.

Widgets read this store, and the Debug Share Extension can write to it after
the app publishes readiness. Debug keeps the same process lock and installation
checks without remote update policy. The Debug Watch companion pairs with
the Debug app. Ordinary development launches exercise Spotlight and local
notifications. Capture and Preview continue to isolate their data and services.

CloudKit, push entitlements, associated domains, remote updates and announcements
are reserved for Release. Debug uses sample ad identifiers. Only the
`Cookle StoreKit` scheme enables the local subscription catalog in Debug.
Widget, notification and intent URLs use `cookle-debug://`. Debug imports
the published file type so both installations understand the same archives.

The first creation of this development store inserts the ordinary offline
fixtures from `CookleLibrary`. Set
`CookleDevelopmentStore.automaticallyInsertsSamples` to `false` before creating a
fresh store to inspect empty states. Reopening an existing store preserves edits
and deliberate emptiness, regardless of that setting. A failed initial insertion
is reported; reopening does not silently retry it.

Create Preview Diaries remains a manual action independent of the initial-seeding
setting. The library owns the expected location for both opening and insertion.
It checks the group location at startup and rejects CloudKit, read-only,
in-memory, and multi-configuration stores for sample insertion. Insertion requires no pending edits
and checks all eight model types for emptiness. Fixture generation and the
single save run synchronously with autosave disabled; a failure rolls back only
those newly pending fixtures. Repeated insertion into a populated store is
rejected. Inspector deletion also requires the separate development store before
entering the existing guarded mutation workflow.

SwiftUI Previews and the capture workflow use the same fixture definitions in
isolated in-memory stores. Their setup path is separate from manual
insertion into the persistent development store. Use a deliberately prepared
Release configuration to verify the normal user-store path.

## Scope

This implements the access and build-capability split proposed in #166. See the
[sample data guide](sample-data.md) for the shared profiles and capture workflow.
The broader settings information-architecture review is tracked in #140.
