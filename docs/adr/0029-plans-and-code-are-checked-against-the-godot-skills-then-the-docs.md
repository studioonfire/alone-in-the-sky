# Plans and code are checked against the Godot skills, then the local docs, then the official docs

An agent writing a plan or code for this game makes dozens of small choices: where a node gets its data, how a string is marked for translation, whether a scene is loaded or preloaded. Left to judgment, those choices drift from Godot's documented practice; the first review of the foundation found nineteen such drifts in code that passed every gate. So every plan and every review checks each task, in this order, against:

1. **The GodotPrompter skills** (`godot-prompter@skillsmith`, installed for the owner's user) named for its area in `AGENTS.md` § Before planning or writing code. The agent loads each one and applies it.
2. **The local docs**: `AGENTS.md`, `CONTEXT.md`, `docs/adr/` and the guide for the area.
3. **The official Godot docs**, through Context7 `/websites/godotengine_en_stable`, for every engine API and pattern the task uses.

The order is the order of reading, not of authority. When two sources disagree, the local docs decide project choices (an ADR beats a skill), the official docs decide engine facts (a skill's snippet that the docs contradict is wrong), and a disagreement worth keeping becomes an ADR. A plan records the skills it loaded in its `## Documentation checked` section, next to the documents; a review that names no skill has not happened.

Rules that a tool can check are enforced by one, so they hold without anyone remembering them: a script's file name matches its `class_name` (`class-name-file` hook), `tr()` takes only a string literal (`literal-tr`), game code never calls `load()` (`no-runtime-load`), and every `tr()` literal is in the translation template (`test_every_tr_literal_is_in_template`). The rest live in `docs/guides/gdscript-style.md`, each with its source.

## Considered Options

- **Official docs only**: they hold the facts but say little about structure (where dependencies come from, what a component may read), which is where the drifts were.
- **Skills only**: community skills are generic and sometimes contradict this project's decisions (a global event bus, CSV translations); they cannot be the last word.
- **Review after coding only**: the nineteen drifts were found that way, after the code existed and had to be rewritten; checking the plan first is cheaper.

Sources: <https://github.com/jame581/GodotPrompter>, <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html>, <https://docs.godotengine.org/en/stable/tutorials/best_practices/index.html>.
