# Repository guidance

## Tests: behavior and contracts, independent of guide content

Read `tests/README.md` before adding or changing tests.

- Test engine behavior with small synthetic routes, quests, characters and transport graphs. Reproduce the mechanism behind a bug, rather than loading the guide in which it was reported.
- Never freeze a maintained route's name, label, filename, count, quest IDs, boss order, coordinates, optional conditions or exact itinerary in a regression test. Renaming a guide, removing an optional condition or editing its content must not require updating engine tests.
- Validate shipped data with one set of common rules applied to every discovered declaration. Discover files/catalog entries; do not maintain lists of real routes or duplicate production data as expected fixtures. Check types, supported fields, valid references where required by the engine, and internal consistency. Do not turn editorial choices into schema requirements.
- Synthetic fixtures may have exact expected values: assert independently chosen outcomes, positive and negative cases, boundaries, state changes and failure recovery. Do not compute the expected result with the implementation being tested or replace useful assertions with mere no-crash checks.
- Navigation regressions follow the same rule: controlled graphs for routing/access/cost behavior, common integrity checks for the live catalogs. Specific client API IDs are appropriate only when testing an API contract, not to require a particular guide or journey to exist.
- Tests are read-only with respect to tracked source files. Repairs and generators are explicit tools; test them only on temporary fixtures. Never silently repair a route to make validation pass.
- Before finishing, run `python tests/run.py` (or `.venv/Scripts/python.exe tests/run.py` on this checkout). Explain actual failures; do not delete coverage or weaken assertions just to obtain a green run.
- Run both Lua lint checks from the CI workflow, `luacheck ./APR-Core` and `luacheck ./Routes`, alongside the full test suite. Resolve warnings introduced by the change and report any remaining failures.

## Route authoring: transport notes and pickup ranges

- Across all routes and zones, put informational instructions for activities during a transport wait or ride (crafting, first aid, summoning, buffs, etc.) on the corresponding `Tram`, `Boat`, `Zeppelin` or flight step. Preserve class/race conditions when splitting transport variants; the following `PickUp` step should describe quest acceptance. Explicit preparation actions such as `UseSpell` keep their own action steps and instructions.
- Across all routes and zones, a stationary NPC's `PickUp` should omit `Range` or use an explicit value between 2 and 5. Larger pickup ranges are reserved for documented patrols or moving quest givers that need them. Inventory-item quest starters do not need an interaction range.
- Keep these authoring choices out of engine regression fixtures and schema constraints; review route content directly.

## Translations and user-facing text

### 1. Text selection

For any translation work, follow this order strictly:

1. Use WoW GlobalStrings first whenever a compatible entry exists.
2. If no compatible GlobalString exists, reuse an existing key already present on CurseForge.
3. Create a new translation key only as a last resort, when no compatible key exists in either source above.

### 2. Translation keys

- Use descriptive uppercase names separated by underscores.
- Use a prefix identifying the family and subject, such as `FOREVER_PROF_COOKING_BOILED_CLAMS`.
- Do not use hashes or opaque numbers.
- Do not include levels, quantities or step numbers that may change.
- Use the same key in all **11 languages**; only the value is translated.
- When renaming a key, update every reference and preserve existing translations without rewriting them.
- `FOREVER_` is allowed in internal keys.

### 3. Translation values

- Write natural text in each language.
- In all **11 languages**, every translation must respect World of Warcraft's localized names and terminology for the relevant client. This applies to NPCs, mobs, bosses, items, quests, spells, abilities, locations, professions, factions and all other game entities.
- Obtain these names from official localized WoW client data. Use the official name in each target language; never invent a translation, translate a proper name literally or leave a source-language name when an official localized name exists.
- Use the expressions and gameplay vocabulary commonly used by WoW players in each target language. Respect both the game's official terminology and established local player usage; avoid literal translations or expressions that sound unnatural to that language's WoW community. Player shorthand must not replace official names of game entities.
- Do not use decorative brackets: replace `[Head Butt]` with the localized WoW name, for example `Coup de tête` in French.
- Preserve identifiers, format placeholders (`%s`, `%d`, etc.), links and technical markup.
- Displayed route titles must contain neither faction names nor “Forever”.
- Do not add `legacyLabels` for these changes.

### 4. Items in notes

Use WoW item links:

```lua
"|Hitem:265821|hClé du Crépuscule|h"
```

- Keep the same item ID and `|Hitem:…|h…|h` structure in every language.
- Localize the link text using the name supplied by WoW data.
- Do not add `[]`.
- Put quantities in the surrounding sentence, outside the link:

```lua
"Facultatif : récupérez 5 exemplaires de la |Hitem:265821|hClé du Crépuscule|h."
```

The Current Step Frame handles display of the localized name, icon, quality color and tooltip.

### 5. Publication and verification

- Publish new keys and their translations on CurseForge.
- Re-export all **11 languages**.
- Verify key presence, values, official localized WoW names, language-specific player terminology, format placeholders, markup and IDs in all **11 languages**.
- Verify that unrelated existing translations remain identical.

## Commits

- Include the necessary code references.
- Exclude `APR-Core/locales/*.lua`.
- Do not include removed `tools/rxp-*` files.
- Do not include other addon names in tracked files, comments or commit messages; keep comparisons in ignored local reports.

## WoW addon development essentials

- Always verify WoW API compatibility for every target game version used by the addon before proposing or applying changes.
- Confirm any API, event, enum, widget, or function usage against the currently supported client versions.
- When behavior is unclear, inspect how established addons solve the same problem and align with proven patterns.

## Library modification policy

- Do not modify files under [APR-Core/libs/](APR-Core/libs/) by default.
- The only allowed exception is [LibAPRNavigation-1.0](APR-Core/libs/LibAPRNavigation-1.0/) because it is project-owned.
- Any change outside that exception requires explicit user approval.

## Implementation rules for robust addon code

- Prefer Blizzard-supported APIs and avoid deprecated patterns when a supported equivalent exists.
- Keep compatibility and fallbacks explicit between client variants when needed (Retail/Classic branches and patch differences).
- Guard all optional game data and API results (`nil`/missing values) to prevent runtime Lua errors.
- Respect combat lockdown and secure execution constraints; never introduce taint-prone behavior in protected flows.
- Keep event registrations scoped and minimal; unregister listeners no longer needed.
- Avoid unnecessary per-frame work; prefer event-driven logic and cache stable lookups when safe.
- Keep SavedVariables changes backward-compatible and include migration paths when schema changes.
- Preserve existing addon architecture, naming, and module boundaries unless a change is required by the task.
- When adding user-facing text, follow the translation and user-facing text rules above.
