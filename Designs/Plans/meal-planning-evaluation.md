# Meal planning evaluation

The planner helps choose dinner before asking for a full recipe. It sends
completed exchanges with separate user and assistant roles and the next message
to the selected Foundation Models model. A dish opens an editable request for
the existing single-recipe generator. The two operations can be evaluated
independently.

Cookle supports the on-device model from iOS 26. From iOS 27, the existing PCC
entitlement also enables the server model, which Apple documents with a larger
context window for extended conversations. The planner reconstructs a session
from completed messages on each send. This preserves the visible conversation
across an explicit model switch and keeps incomplete attempts out of retries.
A context-limit error offers a fresh conversation.
[LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession)
and [Private Cloud Compute](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute).

## Conversation trials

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

## Assessment

The conversation and recipe handoff are feasible. The Simulator app produced an
editable, unsaved recipe after two on-device messages. The Japanese PCC trial
carried the selection, earlier corrections, and PCC method to the draft screen.
Stopping an on-device reply in the app preserved the message text for retry and
kept the interrupted exchange out of the visible conversation.

Keep the entry in Add Recipe and Recipe Tools while evaluating broader
usability. Before considering a dedicated tab, repeat pantry substitutions and
no-cook requests with unfamiliar ingredients, compare both routes on a physical
device, and observe whether people can pick the dish they meant without
repairing the request. Response quality, request limits, and latency can change
with the model and the operating system.
