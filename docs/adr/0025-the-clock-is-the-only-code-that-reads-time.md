# The Clock is the only code that reads time

Travel will be measured against Server time (ADR 0021), so the first gameplay line must already follow the rules that make a server possible later. The foundation adds a `Clock` autoload, the only code allowed to read time; a hook bans `Time.get_unix_time_from_system`, `Time.get_datetime*`, `Time.get_date*`, `Time.get_time*`, `Time.get_ticks_*` and `OS.get_unix_time` everywhere else. Times are integer milliseconds UTC, stored as integers and read back with `int()`, because JSON numbers parse as floats. Progress is always computed from a start time and now (`now - start`), never by adding up frame deltas, which stop while the app is in the background and drift. Today the Clock reads the device clock; when the server arrives only the Clock changes, to apply the last known server offset.

## Considered Options

- **Write only the rules, build the Clock with the first travel feature**: cheaper today, but every agent-written line before it would read time its own way.
- **Defer entirely**: the first travel feature would likely sum frame time or read the phone clock directly, both of which the server would have to undo.
