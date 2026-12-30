# Berlin Departures

A Garmin Connect IQ watch app in Monkey C. The [README](README.md) has the code structure and the commands for build, test and release.

## Code style

- Do not comment everything. A comment is only for a reason that the code cannot show: an API quirk, a device limit, a policy. Never describe what the next line, function or class does, choose a better name instead
- No `_` prefixes. Class fields are `private`, use `self.x = x` when a parameter has the same name
- Types everywhere: the code must build with `-l 3` without warnings
- `switch` and `enum` instead of long `if` chains and magic values

## Monkey C traps

- `private` does not work in modules, `has` and `hidden` are reserved words
- Everything the glance uses needs `(:glance)`. A glance has about 60 KB of memory
- Build one target at a time: parallel `monkeyc` runs of this project crash
- Large answers are rejected by the watch, keep them near 10 KB
- MIP screens have 64 colours, so check colours on both MIP and AMOLED

## Data

- BVG does not send a platform for every stop, many tram stops have none
- Only the first `results - 1` departures of a BVG answer are complete, later ones may have gaps
- One line can have several final stops in the same direction

## Tests

- One file per module in `tests`, network answers are faked in `Fakes.mc`
- Run all tests before a commit. Look at changes of the screen in the simulator

## Texts

New texts go into all five languages: `resources`, `resources-deu`, `resources-fra`, `resources-rus`, `resources-ukr`.

## Versions

- Major: a big release, almost never
- Minor: any change, such as a feature or new watches
- Patch: only bug fixes

## Git

- Commit, push and release only when asked
- Never commit signing keys
