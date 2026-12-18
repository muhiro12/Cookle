# Privacy Policy

This privacy policy applies to Cookle on iPhone, iPad, and Apple Watch,
including its widgets and share extension.

## Data You Store in Cookle

Cookle lets you create and manage recipes, cooking diary entries, tags, photos,
settings, and related cooking data. This data is stored on your device. If you
enable iCloud sync, supported app data may also be stored in your Apple iCloud
account through Apple's CloudKit services.

The developer does not operate a separate server that receives your recipes,
diary entries, photos, or cooking data.

### Recipe viewing history and Apple Watch

Starting with Cookle 4.6, each recipe stores how often you open it and when
you last viewed it. Cookle uses this information to sort recipes and help you
return to them. This history is included in recipe library exports, even
without photos, and can sync with your recipes when iCloud sync is enabled.

Your iPhone can send recently viewed recipes to your paired Apple Watch.
The watch keeps a local copy of recipe names, ingredients, steps, and notes
so you can read them offline. It can continue to show the last copy until
it receives an update from your iPhone.

### Text you share with Cookle

When you share selected text from another app to Cookle, the share extension
processes it on your device to preview a recipe. It does not send this text
to Private Cloud Compute. You can edit the draft before saving. Only when
you choose Create does the extension save the recipe to the local library
it shares with Cookle. The saved recipe can then sync through iCloud if
you have enabled sync.

## Photos and Recipe Assistance

You can select photos or use the camera to add cooking photos and scan recipe
text. Photo text recognition uses Apple's Vision framework on your device. You
can review the extracted text before using it to fill a recipe form.

When you request an image through Image Playground, Cookle presents Apple's
system interface. Images you choose to use are stored as recipe photos and
follow the device-storage and optional iCloud behavior described above. Apple's
terms and privacy policies apply to that system feature.

## Location Data

Cookle does not request or collect precise location data.

## Advertising and Third-Party Services

Cookle uses Google AdMob to show advertisements. AdMob may collect device,
advertising, usage, diagnostic, or similar data according to Google's own
policies and the choices available on your device. This can include an IP
address used to estimate your device's approximate location.

Cookle uses Google's User Messaging Platform to request updated advertising
consent information and present any required privacy message. When Google
requires a privacy-options entry point, it is available in Cookle's Settings
so you can review or change those choices. Ad requests follow the Google SDK's
current eligibility, and an active premium subscription suppresses ads.

Cookle also uses Apple services such as iCloud, StoreKit, App Store purchases,
push notification infrastructure, and system frameworks. Those services are
provided by Apple and are governed by Apple's terms and privacy policies.

Third-party privacy information:

- [Google Privacy Policy](https://policies.google.com/privacy)
- [Apple Privacy Policy](https://www.apple.com/legal/privacy/)

## Network Access

Cookle may use network access for advertisements, StoreKit purchases,
subscription status, iCloud sync, and remote configuration checks such as
whether the current app version must be updated.

When you choose to open a recipe website in Cookle, your device connects to that
website and may load its embedded third-party resources. Those providers receive
normal web requests and handle them under their own privacy policies. Cookle uses
a nonpersistent web browsing data store for this flow.

### Recipe processing in the main app

In Cookle 4.4, text extraction runs on your device. When you ask Cookle to
create a recipe idea from ingredients or preferences, your request and Cookle's
processing instructions are sent to Apple's Private Cloud Compute.

Starting with Cookle 4.5, you can review and edit recipe text before
creating a draft.
For text from a photo, a website, or the clipboard, on-device processing is
selected by default. For recipe ideas from ingredients or preferences, Cookle
prefers Private Cloud Compute on supported systems running iOS 27 or later.
In Cookle 4.6, if that method is unavailable when you open the form, Cookle
selects the on-device model when available. You can choose among available
methods before each request.

When you choose this device, the recipe text or cooking request is processed
locally. When you use Apple's Private Cloud Compute, Cookle sends the recipe
text or cooking request and processing instructions to Apple. Photo text
recognition happens on your device. Cookle has no developer-operated AI server.
In the app, you review the draft in the recipe form and choose whether to save it.
In Shortcuts, Infer Recipe processes text on your device. Infer Recipe with
Private Cloud Compute sends the supplied text to Apple. Both actions return
the extracted fields to your shortcut without saving a recipe. For
website imports, the source address is included in the editable recipe note.
Saved recipes follow the device-storage and optional iCloud behavior described
above. Cookle does not automatically attach images from the source website.

### Meal planning

In versions that offer Plan a Meal, you can choose the processing method
before sending a message. A new conversation selects Private Cloud Compute
on supported systems when it is available and its usage limit permits.
You can switch to on-device processing before sending.

When you send with Private Cloud Compute, Cookle sends your message, earlier
messages and replies in the conversation, and cooking instructions from the
app to Apple. “Use My Recipes and Diary” is initially on. With it enabled,
the request can also include selected recipe names, ingredient names, servings,
cooking times, and recent meal groupings with dish names, meal types and how
many days ago they were logged. Turning it off stops Cookle from adding fresh
records. Details already mentioned in the conversation can still accompany
later messages. With on-device processing, the model handles this input locally.

The conversation stays in the open planner. If you select a dish to draft,
you can review and edit the request, including the conversation, and choose
the processing method before creating a draft. You choose whether to save
the resulting recipe.

## Diagnostics

Cookle keeps diagnostic information on your device, including warnings,
events related to opening Settings, and crash or hang reports when available.
Diagnostic Mode records additional events. You can review the report before
choosing whether and with whom to share it.

## Data Export

You can export recipes, cooking diary entries, and photos as a Cookle backup to
a destination you choose. If you select storage operated by another provider,
that provider handles the exported file under its own terms and privacy policy.

## Data Deletion

You can delete Cookle's locally stored app data from inside the app where data
deletion controls are provided. You can also remove the app from your device to
delete local app data according to iOS behavior.

If iCloud sync is enabled, deleting synced data may also affect data stored in
your iCloud account. You can manage iCloud app data through Apple's iCloud
settings.

## Children

Cookle is not directed to children under 13. The developer does not knowingly
collect personal information from children under 13.

## Changes

This policy may be updated from time to time. Updates are published on this
page.

This update describes recipe viewing history, Apple Watch, shared text,
meal planning, and diagnostics in Cookle 4.6.

## Contact

If you have questions about this privacy policy, contact the developer at
<https://twitter.com/muhiro_12>.
