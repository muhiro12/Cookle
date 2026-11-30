# Meal planning evaluation

The planner helps a cook decide what to make, including dishes they have
already saved. It sends completed exchanges with separate user and assistant
roles plus the new question to the selected Foundation Models model. A cook
can follow a saved dish back to its recipe or explicitly ask for a new draft.

Cookle supports the on-device model from iOS 26. From iOS 27, the existing PCC
entitlement also enables the server model, which Apple documents with a larger
context window for extended conversations. The planner reconstructs a session
from completed messages on each send. This preserves the visible conversation
across an explicit model switch and keeps incomplete attempts out of retries.
A context-limit error offers a fresh conversation.
[LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession)
and [Private Cloud Compute](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute).

## Initial conversation trials

These synthetic trials used Xcode 27.2 and an iOS 27.2 iPhone Simulator.
On-device trials called the app's planning operation from a Simulator probe.
PCC trials used the signed Cookle app and its processing picker. Physical-device
latency was outside this trial.

| Initial request | Follow-up | Observation |
| --- | --- | --- |
| In Japanese, describe curry for lunch and salmon the night before. Ask for a dairy-free main and side for two in 20 minutes using only tofu, cabbage, shimeji and basic seasonings. | Change to three servings, replace only the side, require no heat for it, then ask for just its name. | Both routes produced individual dishes and ended with a cabbage side. PCC kept the main in the intermediate reply and offered a single selectable side in the final reply. Its initial side mentioned salted kelp with a seasoning alternative. The final on-device reply was a plain dish name without a selection marker. |
| In Japanese, say that dinner is undecided and the cook is tired. | Offer tomatoes and cucumber and ask for one side that requires only a knife. | The final on-device run asked what food was available and then named a tomato and cucumber salad. An earlier prompt invented a previous meal. |
| In Japanese, say that pasta was yesterday's dinner. Ask for a no-cook main for one with silken tofu, cucumber, soy sauce and vinegar. | Correct the pantry and ask for a cucumber side without tofu. | The on-device model changed the main to a cucumber side and removed tofu. |
| In English, mention tuna for lunch and request one fish-free main for two with rice, chickpeas and carrots. | Change to one portion and remove carrots. | The on-device model removed carrots but introduced lentils as if they were available. |

The final on-device run returned nine replies across four conversations. Seven of
the eight replies that proposed dishes supplied at least one selectable name
when replayed through the final app parser. This measures recognition of choices
in those exact replies. A recognized dish can still violate a cooking constraint.

## What changed during the trials

- Asking for a structured answer and an array of dishes made choices easy to
  extract, but the on-device model repeatedly suggested sautéed mushrooms after
  the user asked for a no-cook side. Adding a generated constraint summary
  introduced assumptions about ingredients and equipment.
- Short conversational responses worked better in these trials. Japanese
  instructions reduced language mixing, though models sometimes skipped the
  requested dish markers. The app also recognizes clearly labeled Japanese
  mains and sides and lets the person enter a dish name directly.
- An early free-text reply suggested uncooked shimeji. The Japanese instructions
  now address ingredients that require heat. The final sample cannot establish
  that changes to prompts reliably prevent unsafe advice.
- On-device processing is the initial choice for a new conversation. It supports
  short exchanges without spending a PCC request on each turn. PCC remains an
  explicit option and can receive the existing conversation on the next send.

## Initial assessment

The conversation and recipe handoff are feasible. The Simulator app produced an
editable, unsaved recipe after two on-device messages. The Japanese PCC trial
carried the selection, earlier corrections, and PCC method to the draft screen.
Stopping an on-device reply in the app preserved the message text for retry and
kept the interrupted exchange out of the visible conversation.

The initial prototype opened from Add Recipe and Recipe Tools. Before
considering a dedicated tab, repeat pantry substitutions and
no-cook requests with unfamiliar ingredients, compare both routes on a physical
device, and observe whether people can pick the dish they meant without
repairing the request. Response quality, request limits, and latency can change
with the model and the operating system.

## Reusing recipes and diary meals

The follow-up trials opened the planner directly from Diary in a signed
Simulator build with an isolated sample store. Yesterday's lunch paired
Chicken Stir Fry and Vegetable Soup. Recipe facts were available to both
routes. The user could turn off access before sending.

- Each send can include up to five recipe summaries and six meal groupings from
  the four most recent diary records through today. A grouping contains at
  most four dish names. Recipe summaries include up to eight ingredient names,
  servings and cooking time when recorded. The local selection uses the current
  question, earlier user messages, recent diary appearances and edit order.
  This is a bounded selection, so a missing result cannot establish that the
  cook has never logged or saved a dish.
- A mention from the selected records or an explicitly named dish in the
  reply can link to a local recipe. Exact dish-name lookup also searches the
  rest of the catalog on the device. Duplicate names do not create automatic
  links or inline draft actions.
  Store IDs, notes, photos and steps are excluded from the record data.
  Text already visible in the conversation continues to accompany later turns
  even after turning off access. Switching to PCC and sending includes the
  conversation and any newly selected records.
- In the first PCC trial, the model correctly identified the lunch pairing but
  proposed a second main and a 120-minute stew when the cook wanted one filling
  soup. After changing the instructions to keep the chosen dish and suggest
  a practical adjustment, it proposed cutting the soup's potatoes and onions
  into larger pieces. From the saved soup, the cook could choose Dinner in
  Add to Today's Diary and return to the chat. The optional draft review kept
  PCC selected.
- One on-device trial responded to a request for something crunchy instead of
  soup by suggesting soup again. Naming a real dish and opening the right
  record are independently testable. The shorter Japanese instructions produced
  Chicken Stir Fry after the change to a crunchy dish, but the same run first
  recommended Beef Stew from dinner for a question about lunch. The cook's
  reported tiredness also sat poorly with its 120-minute cooking time.
- With library access off, the revised Japanese on-device instructions prompted
  the model to ask a cook who wanted less washing up what they felt like
  eating. When given tofu, cabbage and one frying pan, it proposed a warm
  stir-fry. It also mentioned sesame without checking availability. Explicit
  draft creation delivered an editable tofu and cabbage recipe.

## Combining saved dishes and original suggestions

With the sample library enabled, both routes received the same two Japanese
requests. The first kept the saved Chicken Stir Fry and asked for an original
side using cucumber and vinegar. The second replaced both dishes and asked
for a new main and side using tofu, tomato, cucumber, salt and oil.

- PCC suggested a cucumber and vinegar side alongside the saved stir-fry.
  The same reply linked the saved main and opened draft review for the side.
  When asked to replace both, it proposed a tofu and tomato main and a
  cucumber side with library access still enabled.
- On-device replies could suggest the requested pairing in conversation, but
  sometimes omitted the dish markers, asked again about an already settled
  preference, or kept the stir-fry after the cook changed their mind. A cook
  can enter the dish name directly when an inline action is missing.
