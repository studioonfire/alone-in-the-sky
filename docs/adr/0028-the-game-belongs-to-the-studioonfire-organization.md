# The game belongs to the studioonfire organization

The repository is `studioonfire/alone-in-the-sky`, public, in a free GitHub organization rather than the owner's personal account, and the Android application ID is `com.studioonfire.aloneinthesky` (debug builds add `.debug`). The owner wants the game independent of their personal name, and a collaborator (the musician) will join: in an organization they are a member with their own permissions, and CI secrets and branch rules belong to the project, not to one person. The application ID can never change once an app is published on Google Play, because a new ID is a different app, so it is fixed now, from the organization's name.

The repository is public during development because a private repository on GitHub's free organization plan has no branch protection (needed by `/iso-init-repo`'s PR-only flow and required checks) and only 2,000 CI minutes a month. The owner plans to make it private once development is done; at that point the organization moves to a paid plan or the branch rules and the per-push Android build are given up, and that change gets its own ADR.

## Considered Options

- **The owner's personal account**: no setup, and a later transfer keeps redirects, but it ties the game and its secrets to one person.
- **An organization the owner already belongs to (`organizationonfire`)**: no setup, but its name does not match the studio name the application ID uses.
- **A private repository**: hides the code, but loses branch protection and unlimited CI on the free plan.

## Amended 2026-12-10 (dev, not debug)

Dev builds add `.dev` to the application ID, not `.debug` (ADR 0017).
