# Cookle 3.9 release record

Cookle 3.9 appeared on the Japanese App Store on September 13, 2026.
The [release tag][release] points to the verified candidate,
`816df9df32c65e638af7e881d9a876114f2b1aee`. Xcode Cloud build 459
passed tests, archive, exports, and TestFlight processing for that commit.
The library suite recorded 1,108 executions across four Simulator destinations.

The owner created a recipe on the released iPhone app and saw it on the
released iPad app. Reverse sync, photo fidelity, offline recovery, purchases,
and destructive restore were outside that observation.

The comparison with 3.8 found no schema or migration-stage change. The new
backup format rejected duplicate same-day diaries during export and restore.
Other open items at release included subscription catalog failures and
reconciliation of the privacy declarations with actual SDK behavior.

The [full September verification record][evidence] preserves the dated
results, fixes, and outstanding device checks for this release.

[release]: https://github.com/muhiro12/Cookle/releases/tag/3.9
[evidence]: https://github.com/muhiro12/Cookle/blob/61155b6cf22e2d08d8d20295ea2e2bf520e4aa31/Designs/Plans/september-release-readiness.md
