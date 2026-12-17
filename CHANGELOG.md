# Changelog

## 1.1.0 (2026-12-17)

### Changed
- Exit is now option **0**. Options 1 to 5 (Enable, Disable, Toggle, Undo, Restart as Administrator) are unchanged.
- Refreshed look: colour theme, cleaner header with the repository link and version, bracketed menu keys, and coloured `[ OK ]` / `[ INFO ]` / `[ ERROR ]` messages.
- The first screen shows the registry path, the live `AllowAllTrustedApps` state, and the state captured at launch (what Undo restores). The initial state is also logged.

### Fixed
- **Toggle** no longer errors. `Test-Path $RegPath -and (...)` was being parsed as extra Test-Path arguments.
- **Exit** now prints where the log file was saved. `break 2` wasn't a valid loop label.

## 1.0.0

- First release: menu to enable, disable, toggle and undo the Appx `AllowAllTrustedApps` policy, self-elevation, and a timestamped log file.
