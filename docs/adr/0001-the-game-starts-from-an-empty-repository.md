# The game starts from an empty repository; nothing is carried over from quitestars

Alone in the Sky is the game first prototyped as quitestars. Quitestars was written fast with an agent and is no longer understood or trusted by its owner: its last ten commits are fix-churn on HUD panels, its 17 design documents claim decisions no code honours, and it committed a signing keystore. This repository starts empty, public, under `/iso-init-repo` governance, and copies no code, asset, setting or document from quitestars. Quitestars is archived read-only on GitHub with a pointer here.

## Considered Options

- **Rename quitestars and start an orphan branch**: keeps issues and the URL, but old branches, workflows and issues linger, and agents still find the old docs.
- **Rename and delete everything in one commit**: the old history, keystore included, stays in the same log forever.

## Consequences

- Planning skills read every document in a repository as binding; keeping the old docs in the tree would have steered every future plan.
- The keystore in quitestars' history is treated as burned; no key from it is ever reused.
