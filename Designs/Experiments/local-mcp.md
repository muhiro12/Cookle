# Local MCP on Mac

Cookle uses the same native app target and open recipe library for manual
and MCP actions. Mac is not Catalyst. MCP is off by default and available
only in the native Mac app. The stdio relay launches the same executable
with `--mcp` and skips app startup, migrations, CloudKit and SwiftData.
It forwards bytes to a Unix domain socket in the app sandbox; there is
no TCP port.

Open Cookle on Mac, then Settings → MCP and enable the server. Copy the
Codex setup command and run it once in Terminal. Keep Cookle running.
Debug and Release have separate bundle identifiers, app groups,
sockets and preferences. Reconnect after restarting the app.

Listing tools does not require authorization. Before the first tool
call, Cookle verifies the relay's audit token and code directory hash,
then the immediate parent's Developer ID Application signature and
hardened runtime. The app displays that client's signing identifier
and Team ID. The person can deny access, allow for 24 hours, or always
allow it. Expiration starts at the time of approval, not reconnect or
tool use. Revoking a client disconnects it; disabling MCP disconnects
all clients and clears their grants. Quitting preserves permissions.
Authorization cannot undo a completed operation.

The available actions are explicitly mapped from discoverable App
Intents and reuse the open assembly, its shared library Operations,
and the canonical mutation service. No separate store is initialized.
A write can succeed before the connection is interrupted: query the
result before retrying.

The first implementation exposes recipe searches and reads, diary reads,
navigation, recipe and diary creation, and adding a recipe to today's diary.
Text-only recipe updates use the same Update Recipe intent draft and preserve
existing photos (#196). A read returns a revision based on editable recipe
text and the precise modification timestamp; updates require that revision
and revalidate it inside the existing mutation boundary before saving.
Deletion requires the app's reviewed-impact and latest-record contract;
it is not exposed by this candidate.
Do not reuse an initial client grant if future tool additions expand
the scope of its authorization.

Mac signing, sandbox authorization, a disposable signed relay probe,
native Mac widgets and Share Extension, localized UI and production
CloudKit sync require separate verification. Widgets and Share Extension
use the same targets with platform-native presentation; Watch remains
embedded only on iOS. The Mac edition must not be described as qualified
for distribution before these gaps are resolved.
