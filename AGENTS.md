# hub Development Guide

## Workflow

### REQUIRED: After every change

- MUST use test-driven development when feasible: write or update a failing test that captures the intended behavior before changing implementation, then make it pass. If TDD is not feasible, document the reason in the final response or PR notes.
- MUST run worktree-safe local tests from the repo, such as `make test-fast` or `make test-local`, before committing
- MUST use `./scripts/hub` (or an absolute path to this worktree's `scripts/hub`) for local CLI checks; do not rely on `hub` from `$PATH`
- MUST NOT run `hub install`, `hub reboot`, `hub up`, or `hub down` on a development machine for ordinary worktree validation unless the task explicitly requires testing the live installed Hub
- MUST make changes on a non-`main` branch; never commit directly on `main`
- MUST create a git commit and push the branch after every completed set of changes
- MUST open a PR and enable auto-merge on it; do not wait for checks or merge manually

### Pull request flow

- Always create changes on a branch and open a PR; do not push directly to `main`.
- Push completed changes to the PR branch, not to `main`.
- Enable auto-merge on the PR (`gh pr merge --auto --squash`, or the repo's default merge method) and stop there. PR checks include integration tests, and auto-merge will complete the merge once they pass — do not wait for checks or merge manually.

## PR Style

simple
This is a simple repo. Use a concise title and one-paragraph body; no ticket numbers and no formal PR template are needed.

### Live integration failure repair

- Live integration failures create or update a GitHub issue titled `Live integration failure on main`.
- The issue includes the failing commit SHA, workflow run URL, and captured test output.
- Local repair automation may use Codex or Claude Code on the `Gall` runner to diagnose the failure.
- Repair agents MUST create a branch from current `main`, make the smallest safe fix, run relevant tests, and open a PR.
- Repair agents MUST NOT push fixes directly to `main`.

## Project Structure

- `scripts/hub` - Main shell script (install, up, down, new, list, remove, rename, open, apps, tree commands)
- `~/Library/LaunchAgents/sh.hub.autoupdate.plist` - Daily LaunchAgent written by `hub install` (`deploy_autoupdate_launch_agent`); runs `hub install` every 24h, logs to `$HUB_RUNTIME_DIR/hub-autoupdate.log`; `HUB_SKIP_AUTOUPDATE=1` skips it
- `scripts/lib/apps_flow.sh` - Shared helpers for the app-picker and `hub apps` subcommand (sourced by scripts/hub)
- `scripts/lib/open_url.sh` - Helpers for `hub open-url`: encoding the URL for launch templates, redacting it for logs, and URL groups with their per-group lock and state (sourced by scripts/hub). Must stay bash 3.2 compatible; the HTTP handler starts `hub open-url` with Launch Services' minimal PATH, so it runs under `/bin/bash`
- `scripts/lib/swift_prebuilt.sh` - Fingerprint-checked prebuilt-binary install helpers (sourced by scripts/hub); lets `hub install` skip swiftc entirely when a matching binary is committed
- `scripts/lib/swift_tools_manifest.sh` - Canonical list of Swift tools/sources that ship prebuilt binaries; shared by scripts/hub, scripts/build-swift-prebuilt.sh, and scripts/check-swift-prebuilt.sh
- `scripts/lib/terminal_command_runner.zsh` - Stable zsh runner for opaque NUL-delimited terminal command requests; deployed to `~/.config/hub/terminal_command_runner`
- `scripts/lib/shell_env.sh` - Sourced into every interactive bash/zsh session via `.hub-shell-integration`; derives the current workspace from `$PWD` against `workspaces.json` and exports `HUB_WORKSPACE_ID` / `HUB_WORKSPACE_UID` so they are set in every terminal hub opens, for all launchers. Runs at startup and on `chpwd`/`PROMPT_COMMAND` to handle osascript terminals that `cd` after `.zshrc`
- `scripts/build-swift-prebuilt.sh` - Rebuilds all `lib/prebuilt/` binaries (universal arm64+x86_64) from current sources; run after editing `lib/*.swift` and commit the result. Requires a local Swift toolchain
- `scripts/check-swift-prebuilt.sh` - CI guard that fails if `lib/prebuilt/` is stale relative to `lib/*.swift`
- `lib/prebuilt/` - Committed prebuilt Swift binaries + `.sha256` fingerprints, so ordinary installs need no Xcode/Command Line Tools. Local compilation is opt-in via `HUB_SHOULD_BUILD_SWIFT=1`
- `config/app_presets.json` - Curated `CFBundleIdentifier` → launch-cmd database (`launch`, `url_launch`, `first_url_launch`, `tab_launch`); deployed to `~/.config/hub/app_presets.json` by install. `hub open-url` also reads `tab_launch` from the repo copy, so a preset added there works before the next install
- `config/url_groups.json` - URL groups for `hub open-url` (AWS IAM Identity Center sign-in pages by default): a matching URL opens a window or joins the group's window as a tab. A file of the same name in `~/.config/hub/` replaces it
- `config/aerospace.toml` - AeroSpace config template (`__HUB_SCRIPT__` placeholder replaced during install)
- `config/passthrough_apps.json` - Bundle IDs of remote-desktop apps (Screen Sharing by default). While one is frontmost, Hub Hotkeys switches AeroSpace to its empty `passthrough` mode so local hotkeys reach the remote Mac; deployed once to `~/.config/hub/passthrough_apps.json` (user edits are kept)
- `lib/hotkey_passthrough_policy.swift` - Pure enter/exit decision for passthrough (compiled into `hub_hotkeyd`); `hub passthrough on|off|toggle|status` is the CLI twin, escape key `ctrl-alt-shift-cmd-p`
- `config/action_presets.json` - Shipped `hub actions` presets (`pr`, `jira`, `web`); `{actions_dir}` expands to the deployed scripts dir
- `default-actions/` - Generic scripts behind the default actions; deployed to `~/.config/hub/actions/` by install. Anything user-specific comes from env vars (`HUB_JIRA_HOST`, `HUB_WEB_URL_CMD`) that the script must error on when unset — never hardcode hosts or paths here
- `commands/` - Generic Claude Code slash commands (for example, `hub-new.md`); deployed to `~/.claude/commands/` by install
- `commands.local/` - Gitignored, user-private slash commands (company-specific, etc.); also deployed to `~/.claude/commands/` by install
- `lib/theme.swift` - Shared Cocoa theme/helpers compiled alongside UI binaries
- `lib/hub_bar.swift` - Native Swift Hub Bar (compiled to `~/.config/hub/hub_bar`); replaces the retired SketchyBar dependency
- `lib/new_workspace_dialog.swift` - Workspace creation dialog (compiled to `~/.config/hub/new_workspace_dialog`)
- `lib/confirm_dialog.swift` - Confirmation dialog (compiled to `~/.config/hub/confirm_dialog`)
- `lib/rename_dialog.swift` - Rename dialog (compiled to `~/.config/hub/rename_dialog`)
- `lib/dashboard_dialog.swift` - Dashboard/status overlay dialog (compiled to `~/.config/hub/dashboard_dialog`)
- `lib/output_window.swift` - Generic text output window used by `hub tree` (compiled to `~/.config/hub/output_window`)
- `lib/progress_banner.swift` - Shared progress, modal overlay, and testing-banner HUD (compiled to `~/.config/hub/progress_banner`)
- `lib/app_switcher.swift` - Cmd-Tab-style app-slot switcher (compiled to `~/.config/hub/app_switcher`)
- `lib/log_viewer.swift` - GUI log viewer for `hub log --window` (compiled to `~/.config/hub/log_viewer`)
- `lib/http_handler.swift` - HTTP/HTTPS URL handler daemon; receives Apple Events, shows HUD, opens URL in slot-2 browser through `hub open-url` (compiled into `~/Applications/HubHTTPHandler.app`). It logs and shows URLs without their query or fragment
- `lib/browser_ctl.swift` - Browser control helper for focus/tab management (compiled to `~/.config/hub/browser_ctl`)
- `lib/spatial_order.swift` - CGWindowList geometry helper; in default mode takes window IDs as args and prints them sorted left-to-right; in `--tree` mode reconstructs and prints the AeroSpace tiling tree (compiled to `~/.config/hub/spatial_order`)
- `lib/float_nudge.swift` - Helper that nudges floating windows below the Hub Bar (compiled to `~/.config/hub/float_nudge`)
- `lib/overlay.swift` and `lib/testing_banner.swift` - Legacy HUD sources; current install uses `lib/progress_banner.swift` for overlays and testing banners
- `lib/hide_menu_bar.applescript` - Menu bar toggle via System Settings UI automation
- `~/.config/hub/apps.json` - App launcher configuration (up to 5 slots, created by install)

## Principles

- **Keyboard-first**: All UI must be fully navigable with keyboard alone. Mouse support is secondary. Dialogs should have tab navigation, enter to submit, escape to cancel, and keyboard shortcuts for actions.
- **UI/CLI parity**: Every action available through a GUI dialog or keybinding must also have an equivalent CLI command. Commands without full flags show a GUI dialog; with all flags + `-y`, they execute silently. The same code path runs from both CLI and keybinding.
- **Single-binary Swift UIs**: GUI elements are standalone Swift files compiled with `swiftc -O -framework Cocoa`. No Xcode project, no storyboards.
- **No Xcode/CLT required for ordinary installs**: `hub install` installs prebuilt binaries from `lib/prebuilt/` when their fingerprint matches the current source. After editing any `lib/*.swift` file, run `scripts/build-swift-prebuilt.sh` and commit the refreshed `lib/prebuilt/` binaries; local compilation is otherwise opt-in via `HUB_SHOULD_BUILD_SWIFT=1`. `scripts/check-swift-prebuilt.sh` runs in CI to catch a stale `lib/prebuilt/`.
- **Config is deployed, not symlinked**: `hub install` deploys configs to their destinations. `aerospace.toml` uses an `__HUB_SCRIPT__` placeholder substituted via sed.
- **Worktree-safe development**: Unit and stubbed command tests must run against the worktree copy via `./scripts/hub`, isolated `HUB_CONFIG_DIR` / `HUB_RUNTIME_DIR`, and stubbed system tools. Do not validate worktree changes by reloading, screenshotting, or otherwise exercising the currently running Hub on a development laptop; live Hub behavior is covered by GitHub integration tests on the dedicated macOS runner.
- **Harmless deploy**: Running `./scripts/hub install` is intended to be idempotent, but it deploys configs, compiles binaries, and may reload the running Hub. Do not use it as a routine local validation step from a worktree.
- **Responsiveness first**: UI actions must feel instant. Never block the user waiting for background work (app teardown, window closing, etc.) to complete. Move slow work off the critical path — fire-and-forget or background subshells — so the visible state updates immediately.
- **Dismissable HUDs**: Every floating/always-on-top HUD whose lifetime is tied to an external process (banners, progress overlays — anything launched as a background Swift binary fed via stdin/FIFO) MUST render a manual ✕ dismiss button. If the launching process crashes or is `^C`'d before it sends `QUIT`, the button is the user's only escape hatch. Such windows must set `ignoresMouseEvents = false`. Reuse the `ClickView` dismiss-button pattern in `lib/progress_banner.swift` (hover states + `onPress = { dismiss() }`). Modal overlays that auto-dismiss on a deterministic, short-lived action via `start_overlay` / `stop_overlay` are exempt.

## Agent Tools

- `agents/bin/screenshot-bar` - Captures a screenshot of just the Hub Bar region (top of screen). Use only when intentionally debugging the installed/running Hub outside ordinary worktree validation, such as on the dedicated integration runner. Do not use it to validate routine worktree changes on a development laptop.
- `./scripts/hub testing-banner start|stop|run` - Raise/dismiss a small top-right "stand by" HUD so the user knows not to interact with the UI while intentionally testing the installed/running Hub. Do not use it for routine worktree validation. Always pair `start` with `stop`, even on failure paths.

## Testing Live UI

Ordinary worktree validation must not touch the currently running Hub on a development laptop. Use worktree-safe tests locally and rely on the GitHub integration workflow on the dedicated macOS runner for live Hub behavior.

Only raise the testing banner when you are intentionally testing the installed/running Hub in an environment where that is expected. The banner itself is disruptive, so use it only when necessary.

Raise the banner for:

- Restarting AeroSpace, the Hub Bar, or hub when it causes visible Hub Bar flicker/reload
- Opening a transient UI such as a dialog, HUD, or popup
- Triggering keyboard-shortcut-driven flows where focus matters
- Multi-step verifications where intermediate visible state must persist

Do not raise the banner for:

- Editing files, compiling, reading logs, or running shell commands the user will not see or feel
- Running `./scripts/hub install --no-reload` only when it will not restart visible services

Use this lifecycle:

```bash
./scripts/hub testing-banner start "short description"
# ... do the work ...
./scripts/hub testing-banner stop
```

Or in one shot:

```bash
./scripts/hub testing-banner run your-command --with args
```

Rules:

- Raise the banner before the first disruptive action.
- Always call `stop` when done, including on error paths. The banner is obtrusive by design, so leaving it up is worse than never raising it.
- Keep the message short, under about 40 characters. It is a signal, not a log.

## Progress Overlays

Any hub command that takes more than a moment, such as multi-step system changes, compiling, or network operations, should show a progress overlay so the user knows what is happening.

Use `progress_start` / `progress_step` / `progress_stop`, not `start_overlay`, for ordinary progress. `start_overlay` is reserved for the full-screen install/uninstall modal.

```bash
progress_start "Doing the thing"
progress_step "Step one..."
# ... do step one ...
progress_step "Step two..."
# ... do step two ...
progress_step "Done"
progress_stop
```

- Each `progress_step` call marks the previous step complete and starts the new one with a spinner.
- The final `progress_step "Done"` plus `progress_stop` closes cleanly.
- On error paths, call `progress_error "Short message"` instead of `progress_stop`; it shows a red state and auto-dismisses.
- Keep step labels short and action-oriented, such as `Hiding menu bar...` or `Restarting Dock...`.
