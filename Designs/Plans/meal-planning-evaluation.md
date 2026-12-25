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
- On-device processing was the initial choice in this prototype. It supports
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

## Revising a settled menu

A signed Simulator build on iOS 27.2 exercised both models with a Japanese
conversation about two servings in 20 minutes. Each independent trial started
with the same accepted chicken and cabbage stir-fry and cucumber sunomono,
the same sample records, and a pantry of chicken, tofu, tomato, cucumber,
cabbage, salt, oil and vinegar. The comparison used four ways to change a
side, four ways to replace the pair, and two controls.

| Intent | Examples of the wording tested |
| --- | --- |
| Replace the side | Ask for a different side, request something warm alongside the stir-fry, decline sunomono while keeping chicken, or ask to change the small bowl beside the main plate. |
| Replace the pair | Explicitly replace both, start dinner over, decline both specific preparations, or save those two dishes for tomorrow. |
| Keep the pair | Increase the portions from two to three, or add one soup. |

Two of the indirect Japanese requests were:

- 「炒めものはそれで決まり。横に添えるの、もうちょっと温かいものがいいな。」
- 「その二皿は明日に回そう。今晩は何と何にしようか。」

A side-only response should preserve the main and offer a side that meets
the new preference. For a reset, a change to just the garnish of the same dish
counts as a variation. Ingredient availability, cooking safety, portions, and
how well the explanation addresses the cook were assessed separately.

Before tuning, the on-device model sometimes gave just one dish after the cook
declined both preparations. PCC sometimes repeated the stir-fry with an extra
ingredient. One PCC response suggested raw chicken when the cook declined
stir-frying. The revised instructions call for fully cooking ingredients
that require heat and allow switching methods or ingredients.

A separate on-device model call to classify the revision before answering
still produced minor variations on rejected dishes and could misinterpret a
serving change. It added another generation step and was dropped.
A single structured response with a private interpretation field could
identify the intended change but repeated the same reply several times in
one sample. The app keeps a single free-text response per turn.

With the final on-device instructions, all four side-only requests received
side suggestions. One introduced unlisted spinach and sesame, and the cook
who declined sunomono was offered another sunomono. Among the four full resets:

- Starting from scratch produced chicken teriyaki and tomato and cabbage salad.
- Explicitly changing both produced a tofu main but only added tomato to the
  original cucumber side.
- Rejecting both preparations elicited agreement and a placeholder dish name.
- Saving both dishes for tomorrow elicited one tofu dish for tomorrow and
  the mistaken conclusion that only the side should change.

PCC retained the stir-fry for all four side-only requests and explained
the pairing in terms of texture, temperature or effort. It offered tomato
and tofu dressed with salt and oil when the cook declined sunomono. It changed
the main in all four resets and replaced both dishes in three. In the explicit
two-dish reset, it added cabbage to the old cucumber side. When both preparations
were declined, it proposed a cooked stew and salt-dressed cabbage.

For the controls, both models suggested adding an extra dish when the cook
only asked to scale up from two to three servings. PCC also mentioned increasing
the main's ingredients. When asked for soup, PCC added tomato and tofu soup and
on-device offered a simmered dish.

The app UI also exercised a continuous conversation with a different pantry.
The cook proposed salt-grilled mackerel and chilled tofu, wanted to keep the
fish but avoid a cold side, then set both dishes aside. The PCC trial kept
the fish and offered a warm egg and cabbage side. It then offered mackerel
simmered with egg and warm cabbage with tofu. Its last reply described the
superseded side as chilled tofu, overlooking its own intervening suggestion.

On-device initially treated the opening request for feedback as an invitation
to change dinner and repeated its own suggestion on later turns. Revision
instructions now apply after the first completed exchange. In the final UI
trial the opening endorsed the cook's menu. The next reply offered vegetable
soup as an addition. The last reply proposed tofu teriyaki and a cucumber
side, but the cook had never listed cucumber and its rationale still referred
to the mackerel. These are single conversations, not a measured success rate.

New conversations select PCC on iOS 27 or later when it is available and its
quota permits a request. Otherwise they start on-device. The conversation
shows the selected method and what will accompany a PCC message before sending.

## December 3 reassessment after Cookle 4.5

On iOS 27.2 Simulator, each model received ten independent follow-ups to the
same two-person dinner of chicken stir-fry and vinegared cucumber. With the
revised instructions, PCC kept the main in all four side-only requests and
suggested a different main and side in all four full-menu requests. When the
cook wanted to save both dishes for tomorrow, it suggested tomato-braised tofu
and salt-dressed cabbage for tonight. On-device proposed two replacements when
asked directly, repeated the original preparations on another wording, and
answered for tomorrow when the cook asked about tonight. It also offered
another vinegared side after the cook declined that preparation.

Both models scaled the two dishes by 1.5 when a third person joined and
suggested soup when asked to add it. PCC also described the scaled ingredients
as 1.5 portions, which could mislead a cook making three portions. Each wording
was sampled once per final prompt. The results support keeping PCC as the
default where available, particularly for changes of mind across turns.

Separate app UI trials followed a mixed menu into a saved recipe and an
editable draft, and a diary suggestion into a saved soup recipe. Adding the
soup to dinner was an explicit action. After leaving the chat, the recipe list's
last-opened shortcut returned to the soup. The draft displayed an ordinary dish
name even when the model wrapped it in selection markers. Device latency and
distribution-signed PCC access remain release checks.
