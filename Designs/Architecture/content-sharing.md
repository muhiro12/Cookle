# Content sharing

## Selected journeys

[Issue #151](https://github.com/muhiro12/Cookle/issues/151) asks for a small set
of useful native transfers. The selected addition is sending one displayed
photo to another app, through either Share Photo or a drag. A person can send
a dish picture without exporting the library or sending its recipe text.

Share Photo is available in the photo information screen and the full-screen
photo viewer. The photo collection, recipe photo strip, information preview,
and full-screen image also offer a context menu and a drag source. Swiping the
full-screen viewer changes which photo its toolbar shares. Normal tap navigation
and the visible share action remain available without dragging.

## Existing operations

| Journey | Existing path |
| --- | --- |
| Readable recipe content | Copy Recipe Content and Share Recipe Content |
| Reference to an existing recipe | Share Recipe Link using the existing URL builder |
| Portable library data | Existing `.cookle` export and reviewed import |
| Create a recipe from outside text or photos | Existing text/OCR assistance and unsaved recipe form |
| Receive a single text selection | Cookle Share Extension, automatic preview, optional editing, explicit Create |

Readable content follows [recipe text workflows](recipe-text-workflows.md).
Sharing a recipe link does not transfer its stored recipe or photo data.

## Photo representation

`PhotoShareItem` captures image bytes as a value, without holding a SwiftData
record across the system's deferred transfer. Native `ShareLink` and `draggable`
use the same export-only PNG `DataRepresentation`, named `Cookle-Photo.png`.
There is no new custom UTI or inbound Cookle payload.

`PhotoImageProcessor.sharePNGData` produces a still image from the first frame,
applies orientation, preserves transparency, and limits the longest edge to
the existing stored-photo bound of 2,048 pixels. Re-encoding decoded pixels
omits source metadata, including location and camera information. Recipe names,
other photos, notes, diary history, identifiers, and source URLs are not included.
Visible text or people within the photo remain part of its pixels.

An unreadable photo shows Cannot Share Photo in place of the share action.
If deferred drag encoding fails, it throws instead of forwarding original bytes.
Exporting or cancelling a share never changes the stored photo, its links, or
recipe and diary data. Original-byte portability remains the existing library
export's responsibility.

## Deferred candidates

Recipe-to-diary drops would need a demonstrated advantage over existing selection
and Add to Today actions, while retaining meal selection and review. Incoming image and file drops would add entry points to existing review
workflows; they are separate from text share-sheet intake. Recipe-link dragging
is also deferred: readable content sharing already serves recipients who do not
have the original record.

## Receive recipe text

The system share sheet offers Cookle for ordinary text. The extension loads one
text selection, not a URL, photo, file or batch. The extension starts
source-grounded inference on receipt, using only the on-device method and its
deterministic fallback. The original text stays available during the session.
No text is sent to PCC, fetched from the web, or added to Diary.

The preview shows the unsaved Recipe. Create validates and saves the displayed
draft, then closes the extension. Edit opens the same draft in the form, where
fields can be changed and rows reordered before Create. If inference fails,
the user can correct the text and try again or enter the recipe manually.
Cancelling before Create leaves the library unchanged.

The containing app alone opens or migrates the canonical store and owns
CloudKit mirroring. It publishes an App Group readiness generation for the
current build, schema, and store identity. The extension never creates a
missing store, supplies a migration plan, or obtains a CloudKit entitlement.
The extension checks update requirements using the containing app's identity.
The app retains its existing private policy cache. It copies the current
opaque snapshot to the group directory and binds its digest, or its absence,
to the readiness generation. Reading the mirror preserves the original
observation times. A failed copy or validation disables extension writes.
The app pauses extension writes while policy refresh can change the retained
evidence. If the latest result is not independently
restorable from disk, extension writes remain unavailable. Readiness changes
invalidate an authorization obtained before the asynchronous update check.

The app's canonical mutations and the separate writer use a nonblocking
App Group lock for their synchronous store operations, including owner setup,
archive import, and reset. The extension checks readiness again under that
lock and uses a fresh, non-autosaving, local-only context. A failed write
rolls back. Repeated Create taps in the same session cannot start another
write. A committed recipe reloads its widgets, and existing app foreground
refreshes handle notifications, Spotlight, and Watch. Unsupported or
unprepared cases leave the draft available with an error. There is no
shortcut setup, automatic save, background intake queue, force-open, ad,
purchase, or review prompt.

A fresh install or new build must launch Cookle once to prepare the store.
The Debug extension writes only to the Debug App Group after Cookle Debug
prepares it. Only Release checks the retained update policy.
Direct write qualification must distinguish local simulator
evidence from actual CloudKit export, signed device packaging, and concurrent
or upgraded-store behavior.

## Verification boundary

Library tests verify the image content type, dimensions, source orientation,
transparency, metadata omission, and invalid-input refusal. Consumer builds cover
the native transfer adapter. Runtime verification must cover photo selection,
share-sheet presentation/cancellation, and iPad drag behavior without breaking
tap navigation or paging. Recipient apps decide their supported drop targets;
a successful share-sheet presentation alone does not prove delivery.

## Platform references

- [ShareLink](https://developer.apple.com/documentation/swiftui/sharelink)
- [DataRepresentation](https://developer.apple.com/documentation/coretransferable/datarepresentation)
