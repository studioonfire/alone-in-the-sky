# Godot 4 mobile repo: strictest quality gates (research, 2026-12-10)

All star counts, release tags, licenses and push dates were taken from the GitHub REST API (`gh api repos/...`) on 2026-12-10. Godot behavior was checked against the `4.7.2-stable` source tag. Anything not verified that way is marked **UNVERIFIED**.

**Engine baseline:** latest Godot stable is **4.7.2-stable (2026-08-18)**. The 4.6.x line ended at 4.6.3 (2026-05-20), and 4.8 is in dev snapshots (dev7). The 4.6 and 4.7 release pages list **no new GDScript syntax**: 4.6 brought LSP docstring and debugger changes, and 4.7 added only API additions such as `Tween.tween_await()`. The last syntax additions were `@abstract` and variadic functions in 4.5. So any tool that parses 4.5 syntax covers 4.6 and 4.7. Recommendation: target 4.7.x (gdUnit4 6.2.x supports it). Sources: <https://godotengine.org/releases/4.6/>, <https://godotengine.org/releases/4.7/>

---

## 1. GDScript formatter + linter

| Tool | Stars | Last release | Last push | License | Lint? | Verdict |
|---|---|---|---|---|---|---|
| Scony/godot-gdscript-toolkit (gdformat / gdlint / gdradon / gdparse) | 1642 | **4.5.0 (2025-10-09)** on PyPI and GitHub | 2026-12-09 (active on master) | MIT | Yes, the richest rule set | **Linter: YES (gdlint).** Formatter: fallback only |
| GDQuest/GDScript-formatter (Rust, tree-sitter) | 503 | **0.28.0 (2026-10-30)**, roughly monthly releases | 2026-11-26 | MIT | Basic lint (`lint` subcommand, 17 rules) | **Formatter: YES** |
| Godot built-in formatter | n/a | Not merged. Proposal godot-proposals#3630 open; PRs godot#76211 and godot#97383 open (updated 2026-08-15) | - | MIT | - | Not available; ignore |
| `godot --headless --check-only --script` | built in | 4.7.2 | - | MIT | Compiler errors and warnings-as-errors | Use as a **gate** (section 2), not as a style linter |
| "godot-lint" | - | No serious project found | - | - | - | Ignore |

### gdtoolkit facts

- The 4.5.0 changelog adds `@abstract` and variadic functions, so it parses everything through 4.7 syntax. Unreleased on master: a new `unused-variable` check (2026-12-09), the minimum Python raised to 3.11, and a fix for a formatter crash on bare `return` in a lambda.
- Open bugs worth knowing about:
  - #425: design checks (`function-arguments-number`, `max-returns`, `max-public-methods`) skip `static func`.
  - #430: `@abstract` function ending in `;`.
  - #424 and #404: gdformat produces bad indentation after multiline lambdas.
  - #306: gdformat output does not always satisfy gdlint.
  - #416: disabling more than once doesn't work.
  - #395: `excluded_directories` is ignored when you pass explicit file paths, which is how pre-commit calls it.
- `gdlintrc` is YAML. It is looked up as `gdlintrc` or `.gdlintrc` in the current directory and its parents. Missing keys are filled from the defaults. Generate the full file with `gdlint --dump-default-config`.
- Full option list with defaults, from `gdtoolkit/linter/__init__.py` on master:
  - **Name rules (regex):** `function-name`, `class-name`, `sub-class-name`, `signal-name`, `class-variable-name`, `class-load-variable-name`, `function-variable-name`, `function-preload-variable-name`, `function-argument-name`, `loop-variable-name`, `enum-name`, `enum-element-name`, `constant-name`, `load-constant-name`.
  - **Basic checks:** `duplicated-load`, `expression-not-assigned`, `unnecessary-pass`, `unused-argument`, `unused-variable` (master only), `comparison-with-itself`.
  - **Class checks:** `class-definitions-order` (default order: tools, classnames, extends, docstrings, signals, enums, consts, staticvars, exports, pubvars, prvvars, onreadypubvars, onreadyprvvars, others).
  - **Design checks:** `max-returns` (6), `max-public-methods` (20), `function-arguments-number` (10).
  - **Format checks:** `max-file-lines` (1000), `trailing-whitespace`, `max-line-length` (100), `tab-characters` (1), `mixed-tabs-and-spaces`.
  - **Misc:** `no-elif-return`, `no-else-return`, `excluded_directories` (default `{.git}`), `disable` (list).
- gdformat options: `--check`, `--diff`, `--fast` (skips safety checks), `--line-length`, `--use-spaces`. It reads a `gdformatrc` file with the keys `excluded_directories`, `safety_checks`, `use_spaces` and `line_length` (default 100).
- gdradon (`gdradon cc <paths>`) is labelled "experimental". It has **no threshold flag and always exits 0**, so it needs a grep wrapper (see the snippet below). Output lines look like `F 22:0 foo - B (8)`.
- Ships a `.pre-commit-hooks.yaml` (`gdlint`, `gdformat`) and a GitHub Action (`uses: Scony/godot-gdscript-toolkit@master`).

### GDQuest formatter facts

- Formats a file in milliseconds.
- Flags:
  - `--check` exits 1 when a file needs formatting.
  - `--safe` refuses to write if the meaning would change.
  - `--verify-structure` reparses the output and compares structure (the README calls it "imperfect").
  - `--reorder-code` reorders to the style-guide order. It is **experimental** and cannot be combined with `--safe`.
  - `--max-line-length` defaults to 100.
  - `--quote-style preserve|single|double`.
  - `-x/--exclude`.
- Reads `.editorconfig`:
  - Standard keys: `indent_style`, `indent_size`, `max_line_length`, `insert_final_newline`, `trim_trailing_whitespace`.
  - Formatter keys: `gdscript_formatter_quote_style`, `gdscript_formatter_exclude`, `gdscript_formatter_blank_lines_around_definitions`, `gdscript_formatter_continuation_indent_level`, `gdscript_formatter_indent_blank_lines`.
  - `gdscript_formatter_format_on_save` forces format-on-save in the official Godot add-on for the whole team.
- Its linter has 17 rules:
  - Naming: `function-name`, `class-name`, `signal-name`, `variable-name`, `function-argument-name`, `loop-variable-name`, `enum-name`, `enum-member-name`, `constant-name`.
  - Code checks: `duplicated-load`, `standalone-expression`, `unnecessary-pass`, `unused-argument`, `comparison-with-itself`, `private-access`, `max-line-length`, `no-else-return`.
  - **Missing compared with gdlint:** `max-returns`, `function-arguments-number`, `max-public-methods`, `max-file-lines`, `class-definitions-order`, `no-elif-return`.
  - **Has `private-access`**, which gdlint lacks.
  - Configured only through `--disable` and `--max-line-length`. Inline ignores use `# gdlint-ignore` and `# gdlint-ignore-next-line`.
- `.pre-commit-hooks.yaml` has `gdscript-formatter` and `gdscript-linter`, both `language: rust`. The first install compiles with cargo, which is slow but cached.
- The GitHub Action is community-made: `Modern-Arts-Research-Stories-Next/setup-gdscript-formatter` (stars not checked).

### Recommendation

- **Formatter: GDQuest/GDScript-formatter 0.28.0.** It releases every month, is fast, has an official Godot editor add-on with team-enforced format-on-save, is configured through `.editorconfig`, and has a `--check` mode for CI. Use `--safe` for local writes. Do **not** use `--reorder-code` (experimental): let gdlint's `class-definitions-order` enforce the order instead, and the AI fixes it.
- **Linter: gdlint (gdtoolkit 4.5.0, or pin a master SHA to get `unused-variable`).** It is the only tool with design limits, complexity metrics (gdradon) and ordering checks. Optionally also run `gdscript-formatter lint --disable <everything gdlint covers>` to get `private-access`. Both default to 100 columns, so they agree on line length.
- **Fallback** if running two parsers causes conflicts: use gdformat plus gdlint from one package. The cost is gdformat's open lambda-indentation bugs and an older release.

### Config: `gdlintrc` (strictest sensible)

```yaml
# gdlintrc  (gdtoolkit 4.x; YAML). Keys omitted fall back to defaults.
disable: []
excluded_directories: !!set {.git: null, .godot: null, addons: null}
max-line-length: 100
max-file-lines: 400
function-arguments-number: 5
max-returns: 4
max-public-methods: 12
tab-characters: 1
class-definitions-order:
  - tools
  - classnames
  - extends
  - docstrings
  - signals
  - enums
  - consts
  - staticvars
  - exports
  - pubvars
  - prvvars
  - onreadypubvars
  - onreadyprvvars
  - others
# the rules below are enabled by being present with a null value (as in the defaults)
duplicated-load: null
expression-not-assigned: null
unnecessary-pass: null
unused-argument: null
comparison-with-itself: null
trailing-whitespace: null
mixed-tabs-and-spaces: null
no-elif-return: null
no-else-return: null
# unused-variable: null   # master only (post-4.5.0)
```

The `!!set` syntax matches what `--dump-default-config` emits for a Python set. A plain list also works because the code calls `set(config["excluded_directories"])`. Because of #395, also exclude `addons/` and `.godot/` at the hook level with `exclude:`.

### Config: `.editorconfig` (read by the GDQuest formatter and editorconfig-checker)

```ini
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
trim_trailing_whitespace = true

[*.gd]
indent_style = tab
indent_size = 4
max_line_length = 100
gdscript_formatter_quote_style = double
gdscript_formatter_format_on_save = true

[*.{tscn,tres,godot,import,cfg}]
# Godot-generated files: Godot writes these with its own conventions
indent_style = unset
trim_trailing_whitespace = unset
insert_final_newline = unset

[*.{yml,yaml,md,json}]
indent_style = space
indent_size = 2
```

### gdradon complexity gate (it has no threshold flag)

```bash
# fail on any function or class with rank C or worse (cyclomatic complexity > 10)
! gdradon cc src/ | grep -E ' - [C-F] \('
```

URLs:

- <https://github.com/Scony/godot-gdscript-toolkit> (wiki: /wiki/3.-Linter, /wiki/4.-Formatter)
- <https://github.com/GDQuest/GDScript-formatter>
- <https://www.gdquest.com/library/gdscript_formatter/>
- <https://github.com/godotengine/godot-proposals/issues/3630>
- <https://github.com/godotengine/godot/pull/76211>
- <https://github.com/godotengine/godot/pull/97383>

---

## 2. Godot built-in static checks

### Warning settings

Project settings live under `debug/gdscript/warnings/<name>`, where the value `0` means Ignore, `1` Warn and `2` Error. These are verified in `modules/gdscript/gdscript_warning.{h,cpp}` at the 4.7.2-stable tag. A warning set to **Error** becomes a real compile error: the parser calls `push_error(msg + " (Warning treated as error.)")`, so the script fails to load and `--check-only` fails.

The other settings in the group:

- `debug/gdscript/warnings/enable` (default true).
- `debug/gdscript/warnings/directory_rules`, a dictionary that defaults to `{"res://addons": Exclude}`. It replaced the older `exclude_addons`.
- `debug/gdscript/warnings/renamed_in_godot_4_hint`.

| Warning (setting key) | Default | Recommend | Note |
|---|---|---|---|
| unassigned_variable | Warn | **Error** | |
| unassigned_variable_op_assign | Warn | **Error** | |
| unused_variable | Warn | **Error** | |
| unused_local_constant | Warn | **Error** | |
| unused_private_class_variable | Warn | **Error** | |
| unused_parameter | Warn | **Error** | Prefix the parameter with `_` to silence it intentionally |
| unused_signal | Warn | **Error** | |
| shadowed_variable | Warn | **Error** | |
| shadowed_variable_base_class | Warn | **Error** | |
| shadowed_global_identifier | Warn | **Error** | |
| unreachable_code | Warn | **Error** | |
| unreachable_pattern | Warn | **Error** | |
| standalone_expression | Warn | **Error** | |
| standalone_ternary | Warn | **Error** | |
| incompatible_ternary | Warn | **Error** | |
| **untyped_declaration** | Ignore | **Error** | Forces static types everywhere |
| **inferred_declaration** | Ignore | **Error** (strictest) or Warn | Error bans `:=`. That is stricter than the style guide, which allows `:=` when the type is obvious. With AI authors, explicit types are cheap |
| **unsafe_property_access** | Ignore | **Error** | |
| **unsafe_method_access** | Ignore | **Error** | |
| **unsafe_cast** | Ignore | **Error** | |
| **unsafe_call_argument** | Ignore | **Error** | |
| unsafe_void_return | Warn | **Error** | |
| **return_value_discarded** | Ignore | **Warn** | Error is very noisy (`connect()`, Tween and other APIs return values) and pushes authors toward `@warning_ignore` spam |
| static_called_on_instance | Warn | **Error** | |
| missing_tool | Warn | **Error** | |
| redundant_static_unload | Warn | **Error** | |
| redundant_await | Warn | **Error** | |
| **missing_await** | Ignore | **Error** | A community report says it doesn't fire on 4.4.1 or 4.5.2 (UNVERIFIED on 4.7) |
| assert_always_true | Warn | **Error** | |
| assert_always_false | Warn | **Error** | |
| integer_division | Warn | **Error** | Forces explicit `float()` or `int()` |
| narrowing_conversion | Warn | **Error** | |
| int_as_enum_without_cast | Warn | **Error** | |
| int_as_enum_without_match | Warn | **Error** | |
| enum_variable_without_default | Warn | **Error** | |
| empty_file | Warn | **Error** | |
| deprecated_keyword | Warn | **Error** | |
| confusable_identifier | Warn | **Error** | |
| confusable_local_declaration | Warn | **Error** | |
| confusable_local_usage | Warn | **Error** | |
| confusable_capture_reassignment | Warn | **Error** | |
| confusable_temporary_modification | Warn | **Error** | |
| inference_on_variant | Error | Error | |
| native_method_override | Error | Error | |
| get_node_default_without_onready | Error | Error | |
| onready_with_export | Error | Error | |
| property_used_as_function, constant_used_as_function, function_used_as_property | Warn | Leave | Deprecated and internal |

### `project.godot` snippet

```ini
[debug]

gdscript/warnings/enable=true
gdscript/warnings/directory_rules={"res://addons": 0}
gdscript/warnings/unassigned_variable=2
gdscript/warnings/unassigned_variable_op_assign=2
gdscript/warnings/unused_variable=2
gdscript/warnings/unused_local_constant=2
gdscript/warnings/unused_private_class_variable=2
gdscript/warnings/unused_parameter=2
gdscript/warnings/unused_signal=2
gdscript/warnings/shadowed_variable=2
gdscript/warnings/shadowed_variable_base_class=2
gdscript/warnings/shadowed_global_identifier=2
gdscript/warnings/unreachable_code=2
gdscript/warnings/unreachable_pattern=2
gdscript/warnings/standalone_expression=2
gdscript/warnings/standalone_ternary=2
gdscript/warnings/incompatible_ternary=2
gdscript/warnings/untyped_declaration=2
gdscript/warnings/inferred_declaration=2
gdscript/warnings/unsafe_property_access=2
gdscript/warnings/unsafe_method_access=2
gdscript/warnings/unsafe_cast=2
gdscript/warnings/unsafe_call_argument=2
gdscript/warnings/unsafe_void_return=2
gdscript/warnings/return_value_discarded=1
gdscript/warnings/static_called_on_instance=2
gdscript/warnings/missing_tool=2
gdscript/warnings/redundant_static_unload=2
gdscript/warnings/redundant_await=2
gdscript/warnings/missing_await=2
gdscript/warnings/assert_always_true=2
gdscript/warnings/assert_always_false=2
gdscript/warnings/integer_division=2
gdscript/warnings/narrowing_conversion=2
gdscript/warnings/int_as_enum_without_cast=2
gdscript/warnings/int_as_enum_without_match=2
gdscript/warnings/enum_variable_without_default=2
gdscript/warnings/empty_file=2
gdscript/warnings/deprecated_keyword=2
gdscript/warnings/confusable_identifier=2
gdscript/warnings/confusable_local_declaration=2
gdscript/warnings/confusable_local_usage=2
gdscript/warnings/confusable_capture_reassignment=2
gdscript/warnings/confusable_temporary_modification=2
```

- The `directory_rules` value `0` is the Exclude enum. The editor may serialize the dictionary differently (UNVERIFIED exact text), so set it once in the editor and commit what it writes.
- Without a grep gate (section 4), `@warning_ignore(...)` and `@warning_ignore_start` silently bypass all of these rules.

### Failing CI headless (exit codes are unreliable)

- `--check-only` is defined in `main/main.cpp` at 4.7.2: "Only parse for errors and quit (use with --script)". The code is `return script_res->is_valid() ? EXIT_SUCCESS : EXIT_FAILURE;`, so it **does** return 1 on an invalid script.

- `--import` is defined as "Starts the editor, waits for any resources to be imported, and then quits". It **exits 0 even with script errors.**

- A community-measured report covering 4.4.1 through 4.7.2 found:
  - `--import` with a syntax error prints nothing and exits 0 on 4.5 and later.
  - `--editor --quit` exits 0 when an add-on script fails to compile.
  - `--check-only --script` gives false failures on scripts that reference autoloads, and on `class_name` types when run before `--import`.

  Source: <https://forum.godotengine.org/t/things-that-exit-0-in-godot-4-headless-even-though-they-failed-measured-reproducible/145990> (community source, not official).

- **Recommended gate:**
  1. Run `godot --headless --import` once and ignore its exit code. Run it twice on a fresh clone if needed (UNVERIFIED whether that is necessary on 4.7).
  2. Run a project-wide "load everything" gate. Either use a SceneTree script, or do it inside a gdUnit4 test so autoloads are live. The gate loads every `.gd`, `.tscn` and `.tres` under `res://` (excluding `addons/` and `.godot/`), fails on any null load or invalid script, and calls `quit(1)`.
  3. Also fail the CI step if the log contains `SCRIPT ERROR`, `Parse Error` or `ERROR:`. Run it as `godot ... 2>&1 | tee log; ! grep -E 'SCRIPT ERROR|Parse Error|^ERROR:' log`.
  4. Run the gdUnit4 tests.

```gdscript
# tools/ci/load_all.gd  — run: godot --headless --script res://tools/ci/load_all.gd
extends SceneTree

const ROOTS: Array[String] = ["res://"]
const SKIP: Array[String] = ["res://addons", "res://.godot"]
const EXTS: Array[String] = ["gd", "tscn", "tres", "scn", "res"]

var _failures: int = 0


func _initialize() -> void:
    for root: String in ROOTS:
        _walk(root)
    print("load_all: %d failures" % _failures)
    quit(1 if _failures > 0 else 0)


func _walk(dir_path: String) -> void:
    for skip: String in SKIP:
        if dir_path.begins_with(skip):
            return
    for sub: String in DirAccess.get_directories_at(dir_path):
        _walk(dir_path.path_join(sub))
    for file: String in DirAccess.get_files_at(dir_path):
        if file.get_extension() in EXTS:
            _check(dir_path.path_join(file))


func _check(path: String) -> void:
    var res: Resource = ResourceLoader.load(path)
    if res == null:
        push_error("load_all: cannot load %s" % path)
        _failures += 1
    elif res is Script and not (res as Script).can_instantiate():
        push_error("load_all: invalid script %s" % path)
        _failures += 1
```

Caveat: autoload singletons are not live in a bare `--script` SceneTree, so scripts that reference autoloads by name may fail. That is the same false-positive the forum post describes. If it bites, run the equivalent check as a gdUnit4 test, where the project and its autoloads are loaded (UNVERIFIED that autoloads are registered in gdUnit4's CLI runner; very likely, because it runs the project).

URLs:

- <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/warning_system.html>
- <https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html>
- <https://docs.godotengine.org/en/stable/classes/class_projectsettings.html> (search for `debug/gdscript/warnings`)
- Source: <https://github.com/godotengine/godot/blob/4.7.2-stable/modules/gdscript/gdscript_warning.h>

---

## 3. Test framework

| Tool | Stars | Last release | License | Godot support | CLI / headless | Mocking | Coverage | Verdict |
|---|---|---|---|---|---|---|---|---|
| godot-gdunit-labs/gdUnit4 (moved from MikeSchulze) | 1339 | **v6.2.3 (2026-11-01)**; master is v7.0.0 | MIT | 6.2.x: 4.5 to 4.7.1. v7 (master): 4.7, 4.7.1, 4.8-dev7 | `addons/gdUnit4/runtest.sh -a res://test` with `GODOT_BIN`; exit codes 0 = ok, 100 = failures, 101 = warnings | Mocks and spies for classes **and scenes**, scene runner with touch and input simulation, fuzzing, parameterized tests, JUnit XML and HTML reports | None built in | **YES** |
| godot-gdunit-labs/gdUnit4-action | 65 | v1.4.3 (2026-11-17) | MIT | Godot 4.x, stable/rc/dev | Inputs: `godot-version`, `paths`, `version`, `timeout`, `retries`, `arguments`, `warnings-as-errors`, `headless` (needs gdUnit4 v7 or later; v6 needs `--ignoreHeadlessMode`), `publish-report`, `upload-report`, `report-name` | - | - | Use it |
| bitwes/Gut | 2811 | v9.7.1 (2026-07-10) for Godot 4.7 on the `godot_4_7` branch; v9.6.1 for 4.6 | MIT (LICENSE.md; the API reports "none") | One GUT version per Godot minor | `-gexit` CLI, JUnit export | Doubles, partial doubles, stubs, spies | None | Good, but version-locked per minor. A community report says 9.7.1 fails to compile on 4.4 to 4.6 yet reports "All tests passed" with exit 0 (UNVERIFIED independently) |
| jamie-pate/godot-code-coverage | 28 | none; pushed 2025-12-18 | MIT | Title says Godot 3.5 | - | - | Instrumenting coverage | Not viable for 4.x |
| kphutt/gdmutant (PyPI 0.1.10) | (not checked) | 0.1.10 | - | - | - | - | Mutation testing | Experimental; skip |

**Recommendation: gdUnit4 v6.2.3, moving to v7 once it is released**, with `godot-gdunit-labs/gdUnit4-action@v1` pinned to a SHA.

- The scene runner's touch simulation fits a mobile game.
- Run with `-c` off: the default stops at the first failure.
- Set `warnings-as-errors: true` so exit 101 fails CI.
- **There is no maintained GDScript line-coverage tool for Godot 4.** Use test-presence rules in AGENTS.md and review instead of a coverage percentage.

```yaml
- uses: godot-gdunit-labs/gdUnit4-action@<sha-of-v1.4.3>
  with:
    godot-version: '4.7.2'
    version: 'v6.2.3'
    paths: 'res://test'
    timeout: 10
    warnings-as-errors: true
    publish-report: false   # avoid needing checks: write; upload artifact instead
```

URLs:

- <https://github.com/godot-gdunit-labs/gdUnit4>
- <https://godot-gdunit-labs.github.io/gdUnit4/latest/advanced_testing/cmd/>
- <https://github.com/godot-gdunit-labs/gdUnit4-action>
- <https://github.com/bitwes/Gut>

---

## 4. Repo-wide gates

**House style (verified locally in `/Volumes/Crucial-4T/repo/monorepoonfire`):**

- husky ^9.1.7, with `.husky/pre-commit` calling `pnpm pre-commit`, which runs `pnpm test && pnpm build && lint-staged --allow-empty`.
- `.husky/commit-msg` calls `pnpm commit-msg`, which runs `npx --no -- commitlint --edit`.
- `@commitlint/cli` and `@commitlint/config-conventional` ^19.8.1, configured in `package.json`.

The Godot repo has no Node, so husky (which installs through npm `prepare`) is the wrong fit.

| Tool | Stars | Last release | License | Verdict |
|---|---|---|---|---|
| j178/prek (Rust pre-commit reimplementation, single binary, drop-in `.pre-commit-config.yaml`) | 8926 | v0.6.1 (2026-12-07) | MIT | **YES: hook runner.** Manages Python, Node and Rust toolchains for hooks; used by CPython, Airflow and FastAPI per its README; pre-1.0 |
| pre-commit/pre-commit | 15733 | v4.7.0 (2026-10-13) | MIT | Same config; the fallback runner (needs Python, which gdtoolkit needs anyway) |
| evilmartians/lefthook | 9099 | v2.3.2 (2026-12-07) | MIT | Closest to the husky feel, but it does not install or pin tools. You would need mise or brew for every linter, which means more drift |
| typicode/husky | 35417 | v9.1.7 (2024-11-18) | MIT | No: needs Node and npm `prepare` |
| commitlint via alessandrojcm/commitlint-pre-commit-hook | 194 (commitlint itself 18864, v21.3.0 on 2026-11-28) | hook v9.27.0 | MIT | **YES: commit-msg.** Same rules as the house style (`config-conventional`); prek provisions Node, so the repo needs no package.json |
| commitizen-tools/commitizen (`cz check`) | 3563 | v4.20.1 (2026-11-24) | MIT | Fine alternative (Python), with fewer rule knobs than commitlint |
| cocogitto/cocogitto (`cog verify`) | 1242 | 7.0.0 (2026-03-04); last push 2026-04-22 | MIT | Slowing down; skip |
| compilerla/conventional-pre-commit | 567 | v4.5.0 (2026-10-29) | Apache-2.0 | Lightweight alternative (`--strict --force-scope`) |
| editorconfig-checker | 663 | v4.0.2 (2026-09-19); Python hook wrapper tag 3.11.1 | MIT | **YES** |
| crate-ci/typos | 4249 | v1.53.0 (2026-12-01) | Apache-2.0 | **YES** |
| rvben/rumdl (Rust markdown linter, markdownlint-compatible, 94 rules) | 1734 | v0.4.1 (2026-12-08) | MIT (LICENSE file; the API reports NOASSERTION) | **YES** (no Node) |
| DavidAnson/markdownlint-cli2 | 1002 | tag v0.24.2 (no GitHub release object) | MIT | Alternative (Node) |
| koalaman/shellcheck | 40448 | v0.12.0 (2026-12-03); shellcheck-py hook tag v0.11.0.1 still lags | GPL-3.0 (tool only; doesn't affect the repo) | **YES** |
| rhysd/actionlint | 4476 | v1.7.12 (2026-03-30); last push 2026-07-16 | MIT | **YES** |
| zizmorcore/zizmor | 7278 | v1.33.1 (2026-11-22); hook repo zizmor-pre-commit v1.33.1 | MIT | **YES** (`--persona=pedantic`) |
| gitleaks/gitleaks | 31701 | v8.30.1 (2026-03-21) | MIT | **YES for now.** The README says it is "feature complete", security patches only; the author moved to Betterleaks |
| betterleaks/betterleaks | 3278 | v1.10.1 (2026-11-12); v2 in RC | MIT | Watch it; swap in once v2 is stable. Has a `.pre-commit-hooks.yaml` |
| trufflesecurity/trufflehog | 29973 | v3.100.1 | AGPL-3.0 | Not needed |
| adrienverge/yamllint | 3500 | v1.38.0 (2026-01-13) | GPL-3.0 | **YES** (`strict: true`) |
| pre-commit/pre-commit-hooks | - | v6.0.0 | MIT | **YES**: large-file, case-conflict, private-key, merge-conflict, line-ending hooks |

**Secrets and keystore:** scanners such as gitleaks do **not** catch binary keystores. Add an explicit filename deny hook for `*.keystore`, `*.jks`, `*.p12`, `*.pfx`, `*.pem`, `*.mobileprovision`, `*.p8`, `*.aab` and `*.apk`. Godot 4.1+ keeps export passwords in `res://.godot/export_credentials.cfg`, verified in `editor/export/editor_export.cpp` at 4.7.2. That file is ignored as part of `.godot/`, but `export_presets.cfg` stays committed. Godot 3.x and 4.0 stored credentials in `export_presets.cfg` (per the official docs). Rotate the old repo's upload key: it lives on in git history.

**LFS (official guidance):** the Godot 4.7 "Version control systems" page documents Git LFS:

- Set it up **before the first commit**; it recommends a new repository rather than migrating history.
- Its example `.gitattributes` starts with `* text=auto eol=lf` and covers models, images, audio, fonts, `*.scn`, `*.res` and `*.material`.
- Ignore `.godot/` and `*.translation`.

Recommendation: enable LFS from commit 1 for binary art and audio. GitHub's LFS free quota is UNVERIFIED (check the billing page).

**`.uid` files:** the official 4.4 article says ".uid files are committed to version control", must move together with their script or shader, and should not be added to `.gitignore`. <https://godotengine.org/article/uid-changes-coming-to-godot-4-4/>

### `.pre-commit-config.yaml` (run with `prek install --hook-type pre-commit --hook-type commit-msg`; CI runs `prek run --all-files`)

```yaml
default_install_hook_types: [pre-commit, commit-msg]
default_stages: [pre-commit]
fail_fast: false
exclude: ^(\.godot/|addons/(?!<your_own_addon>))   # vendored addons excluded

repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v6.0.0
    hooks:
      - id: check-added-large-files
        args: [--maxkb=500, --enforce-all]   # LFS-tracked files are not counted
      - id: check-case-conflict
      - id: check-merge-conflict
      - id: check-executables-have-shebangs
      - id: check-shebang-scripts-are-executable
      - id: check-symlinks
      - id: detect-private-key
      - id: end-of-file-fixer
        exclude: \.(tscn|tres|import|godot|cfg)$
      - id: mixed-line-ending
        args: [--fix=lf]
      - id: trailing-whitespace
        exclude: \.(tscn|tres|import|godot|cfg)$
      - id: check-yaml
      - id: check-json
      - id: check-toml
      - id: no-commit-to-branch
        args: [--branch, prod, --branch, test, --branch, dev]

  # GDScript
  - repo: https://github.com/GDQuest/GDScript-formatter
    rev: 0.28.0
    hooks:
      - id: gdscript-formatter
        args: [--check]          # CI-safe; locally drop --check and add --safe to auto-fix
  - repo: https://github.com/Scony/godot-gdscript-toolkit
    rev: 4.5.0                   # or a master SHA for unused-variable
    hooks:
      - id: gdlint

  - repo: local
    hooks:
      - id: gdradon-cc
        name: gdradon complexity <= B
        language: python
        additional_dependencies: ["gdtoolkit==4.5.0"]
        entry: bash -c '! gdradon cc "$@" | grep -E " - [C-F] \("' --
        types: [gdscript]
      - id: no-lint-suppressions
        name: forbid suppressions (warning_ignore / gdlint disable / fmt off)
        language: pygrep
        entry: '@warning_ignore|gdlint:\s*(disable|ignore)|gdlint-ignore|#\s*fmt:\s*off'
        types: [gdscript]
      - id: forbid-signing-material
        name: forbid keystores / signing files / build outputs
        language: fail
        entry: signing material and build outputs must never be committed
        files: \.(keystore|jks|p12|pfx|pem|p8|mobileprovision|aab|apk|ipa)$|export_credentials\.cfg$
      - id: uid-sidecar
        name: every .gd/.gdshader has a committed .uid
        language: system
        entry: bash -c 'for f in "$@"; do [ -f "$f.uid" ] || { echo "missing $f.uid"; exit 1; }; done' --
        files: \.(gd|gdshader)$

  # Repo hygiene
  - repo: https://github.com/editorconfig-checker/editorconfig-checker.python
    rev: 3.11.1
    hooks: [{ id: editorconfig-checker, alias: ec }]
  - repo: https://github.com/crate-ci/typos
    rev: v1.53.0
    hooks: [{ id: typos }]
  - repo: https://github.com/rvben/rumdl-pre-commit
    rev: v0.4.1
    hooks: [{ id: rumdl }]
  - repo: https://github.com/shellcheck-py/shellcheck-py
    rev: v0.11.0.1
    hooks: [{ id: shellcheck, args: [--severity=style, --enable=all] }]
  - repo: https://github.com/rhysd/actionlint
    rev: v1.7.12
    hooks: [{ id: actionlint }]
  - repo: https://github.com/zizmorcore/zizmor-pre-commit
    rev: v1.33.1
    hooks: [{ id: zizmor, args: [--persona=pedantic] }]
  - repo: https://github.com/adrienverge/yamllint
    rev: v1.38.0
    hooks: [{ id: yamllint, args: [--strict] }]
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.30.1
    hooks: [{ id: gitleaks }]

  # Commit messages (same rules as the house husky+commitlint setup, no package.json)
  - repo: https://github.com/alessandrojcm/commitlint-pre-commit-hook
    rev: v9.27.0
    hooks:
      - id: commitlint
        stages: [commit-msg]
        additional_dependencies: ["@commitlint/config-conventional"]
```

Notes on this config:

- The hook IDs were checked against each repo's `.pre-commit-hooks.yaml`: `rumdl` (also `rumdl-check` and `rumdl-fmt`), `zizmor`, `editorconfig-checker`, `typos`, and `betterleaks` for the later swap.
- Pin every `rev` to a commit SHA (`prek autoupdate --freeze`, if prek supports it like pre-commit: UNVERIFIED).
- The uid-sidecar hook assumes Godot generated the `.uid` file. An AI that writes a new `.gd` outside the editor will not have one. Policy: run `godot --headless --import` after creating scripts, which generates the `.uid`, then commit it.

`.commitlintrc.yaml`:

```yaml
extends: ['@commitlint/config-conventional']
rules:
  header-max-length: [2, always, 72]
  body-max-line-length: [2, always, 100]
  scope-empty: [2, never]        # strict: scope required
  subject-case: [2, always, lower-case]
```

`_typos.toml`:

```toml
[files]
extend-exclude = [".godot/", "addons/", "*.tscn", "*.tres", "*.import"]
[default]
check-filename = true
locale = "en"
```

`.yamllint.yaml`: `extends: default` plus `rules: {line-length: {max: 120}, truthy: {check-keys: false}}`.

`.gitattributes` (from the official docs example, with LFS):

```gitattributes
* text=auto eol=lf
*.png filter=lfs diff=lfs merge=lfs -text
*.jpg filter=lfs diff=lfs merge=lfs -text
*.webp filter=lfs diff=lfs merge=lfs -text
*.ogg filter=lfs diff=lfs merge=lfs -text
*.wav filter=lfs diff=lfs merge=lfs -text
*.mp3 filter=lfs diff=lfs merge=lfs -text
*.ttf filter=lfs diff=lfs merge=lfs -text
*.otf filter=lfs diff=lfs merge=lfs -text
*.glb filter=lfs diff=lfs merge=lfs -text
*.blend filter=lfs diff=lfs merge=lfs -text
*.scn filter=lfs diff=lfs merge=lfs -text
*.res filter=lfs diff=lfs merge=lfs -text
```

**CI Godot install:** chickensoft-games/setup-godot (191 stars, v2.4.3 on 2026-10-01, MIT) or the abarichello/godot-ci Docker image (1166 stars, tag 4.7.2-stable, MIT).

URLs:

- <https://github.com/j178/prek>
- <https://prek.j178.dev/>
- <https://github.com/evilmartians/lefthook>
- <https://github.com/alessandrojcm/commitlint-pre-commit-hook>
- <https://github.com/crate-ci/typos>
- <https://github.com/rvben/rumdl>
- <https://docs.zizmor.sh/usage/>
- <https://github.com/gitleaks/gitleaks>
- <https://github.com/betterleaks/betterleaks>
- <https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html>

---

## 5. Godot structure and integrity checks

| Tool | Stars | Status | Verdict |
|---|---|---|---|
| Furkiozknn/godot-refcheck (missing paths, case mismatch, unknown or duplicate `uid://`, uid-path mismatch, stale `.import`, opt-in unused assets, SARIF) | - | **The repo returns 404 on the GitHub API** (deleted or private) | Unusable |
| zednaked/godot-unreachable (reachability from the main scene and autoloads, Python, `--fail`) | 0 | Created 2026-10-14, no release | Too immature; worth copying the idea |
| SeanShaffer88/Godot-AssetCheck | 0 | v1.0.0 (2026-12-06); README says `uid://` is not resolved in v1 | No |
| Built-in: Project > Tools > Orphan Resource Explorer; re-saving scenes fixes UID warnings | built in | Editor-only, no CLI (UNVERIFIED that a headless equivalent exists) | Manual |

**Finding: there is no high-star, maintained tool for this.** Recommendation:

1. Use the `load_all.gd` gate (section 2), which catches broken `ext_resource` paths and UIDs at load time.
2. Add the `uid-sidecar` hook (section 4).
3. Add a ~40-line Python or bash check in `tools/ci/`. It parses `[ext_resource ... uid="uid://..." path="res://..."]` in `.tscn`/`.tres`, then fails when the path is missing, when the path differs only in case (Android and iOS filesystems are case-sensitive; Windows and macOS defaults are not), or when the uid doesn't match the target's `.uid` or `.import` `uid=` entry. Godot resolves UID before path, so a mismatched UID silently loads the **wrong** file.
4. Unused assets: report-only reachability script, not a gate.

---

## 6. AI-coding guardrails for Godot

| Item | Stars | Last push | License | What it does | Verdict |
|---|---|---|---|---|---|
| Coding-Solo/godot-mcp | 6987 | **2026-04-16** (no releases) | MIT | Launches the editor, runs the project in debug, captures debug output and errors, stops it; lists projects; gets the version; scene create/add-node/save; UID get and resave (4.4+). Node >= 18 | **Adopt (optional).** The run-and-capture-errors loop is the valuable part. Maintenance has slowed (no push in about 8 months) |
| youichi-uda/godot-mcp-pro | 656 | 2026-12-10 | "other" (not OSI) | 162 tools | License risk; skip |
| tugcantopaloglu/godot-mcp | 557 | 2026-12-04 | MIT | 162 tools, full engine control | Possible alternative; unreviewed |
| yurineko73/Godot-MCP-Native | 896 | 2026-08-03 | MIT | MCP server in a native Godot plugin | Unreviewed |
| IvanMurzak/Godot-MCP | 410 | 2026-12-05 | Apache-2.0 | Editor plugin + MCP | Unreviewed |
| satelliteoflove/godot-mcp | 198 | 2026-12-04 | MIT | Scene editing, input injection | Unreviewed |
| ryanmazzolini/minimal-godot-mcp | 46 | 2026-12-07 | MIT | Bridges Godot's LSP for instant GDScript diagnostics | Interesting but small |
| Sods2/claude-code-gdscript-lsp (Claude Code LSP plugin, Node TCP-to-stdio bridge to Godot's LSP; needs the editor open) | 7 | 2026-11-03 | MIT | Diagnostics and navigation in Claude Code | Too small; optional |
| alexmeckes/godot-claude-skills (Claude Code plugin with skills) | 68 | 2026-03-24 | MIT | GDScript and Godot skills | Read for ideas only |
| Randroids-Dojo/Godot-Claude-Skills | 48 | 2026-01-19 | - | Skills | Skip |

**Recommendation:** the deterministic gates (formatter, linter, warnings as errors, the load-all gate, gdUnit4) are the real guardrail. On top of them:

- **Claude Code PostToolUse hook** on `Edit|Write` of `*.gd`: run `gdscript-formatter --safe "$file" && gdlint "$file"` so the agent gets feedback immediately.

- **Stop hook or pre-push:** run `prek run --all-files` plus the headless gate.

- **Optional:** Coding-Solo/godot-mcp, so the agent can run the game and read runtime errors.

- **Context7 IDs:** `/websites/godotengine_en_stable` (stable docs, benchmark 71.2) and `/godotengine/godot-docs` (docs source).

- **AGENTS.md** (<https://agents.md/> convention; neither godotengine/godot nor godot-docs ships one, verified 404). Put the rules in AGENTS.md and make CLAUDE.md a one-line `@AGENTS.md`. Content:
  - Exact commands: format, lint, `godot --headless --import`, the load-all gate, the test runner.
  - "Static types on every declaration."
  - "Never add `@warning_ignore`, `# gdlint: disable` or `# fmt: off`." These are enforced by a hook anyway.
  - "Create scripts and scenes through Godot or run `--import` so `.uid` files exist; always commit `.uid`."
  - "Never hand-edit `uid=` in `.tscn`."
  - "Every new public method gets a gdUnit4 test."
  - "Follow the style-guide member order."
  - "Godot 4.7 API only; check Context7 `/websites/godotengine_en_stable` before using an API."

- **Official docs:**
  - Style guide: <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html>
  - Static typing: <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html>
  - Warning system: <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/warning_system.html>

  All three return HTTP 200 as of 2026-12-10.

- **Claude Code LSP plugins:** <https://code.claude.com/docs/en/plugins/code-intelligence>. Language servers do not start in cloud sessions, per those docs.

## UNVERIFIED summary

- `missing_await` firing on 4.7.
- Exact `directory_rules` serialization in `project.godot`.
- Autoload availability in gdUnit4's CLI runner.
- `prek autoupdate --freeze`.
- GitHub LFS quota.
- GUT 9.7.1 false-pass report (community source).
- Whether a headless Orphan Resource Explorer equivalent exists.
