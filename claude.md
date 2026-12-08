## Text

- Dont use `--` in generated texts. Prefer commas or full stops.

## Code Style

Source code formatting should follow the existing conventions in the codebase.

- Always use `then`/`end`, even for single statements.
- Never add comments **unless** they are needed to avoid bugs down the line.
- Avoid 1 character variable names
- Variable names are always camelCase unless it's a modules name

## Type Headers (wowlua-ls)

- Every Lua file under `src/` that uses the addon namespace (all except `src/init.lua`) starts with the typed namespace header:
  ```lua
  local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
  ```
  Use `_` instead of `addonName` when the file doesn't use it, so `unused-local` stays quiet.
- Frames that get custom fields or methods outside the function that creates them get a `---@class` on the `local` that holds them, with `---@field` lines for fields set elsewhere. Script handlers use that local instead of their `self` parameter, which is only typed as the base widget.
- Guard values that can be secret on 12.x (unit names, roles, GUIDs, spell charges and cooldowns) with `canaccessvalue` before comparing them, doing arithmetic on them or using them as table keys.
- The `ItruliaQoL` class is declared once, on the namespace in `src/init.lua`. Don't declare it anywhere else, since a `---@class` above a multi-assignment binds to the first variable.
- Get a module with `ItruliaQoL:GetModule(moduleName)` or create it with `ItruliaQoL:NewModule(moduleName)`. Both are typed through the header, so modules need no annotation of their own.
- Keep `wowlua_ls check .` free of warnings and hints. Fix the cause rather than suppressing it. Only use `---@diagnostic disable-next-line` when the code is correct and the language server can't know it.

## Code Rules

- Prefer using `PixelUtil` for sizing and positioning unless that would cause bugs. Like multiple bars chained together that would lead to inconsistent spacing.
- Update `ellesmere-options.md` whenever you change something in regard of the ellesmere options.

## Commit Rules

- Never commit yourself or add yourself as an author. Always let the user commit themselves
- When asked to resolve merge conflicts, never `git add` those files yourself. This rule does not apply when asked to rebase a branch on top of another.

