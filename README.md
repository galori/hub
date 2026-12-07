# Hub

<img src="assets/hub-logo.png" width="20%" align="right" style="padding:20px; ">

MacOS workspace environment to help focus one's attention on each task while multitasking with AI agents.

<img style="border: 2px green solid" width="1352" height="878" alt="image" src="https://github.com/user-attachments/assets/e0b945be-bd8e-484e-8f82-83a9aca7fa44" />

<br/><br/>

<img alt="image" src="https://github.com/user-attachments/assets/f5e1ac3b-b2e4-439e-bd66-e4fb5142c054" width="40%" align="right" />

<img alt="image" src="https://github.com/user-attachments/assets/db751b46-16a3-42ac-999a-a91d1a034e2e" width="48%" align="left"/>



<br/>

<br clear="all">

## Recommended

Check out the [AeroSpace README](https://github.com/nikitabobko/AeroSpace) - especially the videos, to learn how to use AeroSpace. 

## Keybindings

All keybindings use `Alt` as the modifier (AeroSpace default):

| Key | Action |
|-----|--------|
| `Alt + [1-9, A-Z]` | Switch to workspace |
| `Alt + Shift + [1-9, A-Z]` | Move window to workspace |
| `Alt + H/J/K/L` | Focus left/down/up/right |
| `Alt + Shift + H/J/K/L` | Move window left/down/up/right |
| `Alt + /` | Toggle tiles horizontal/vertical |
| `Alt + ,` | Toggle accordion layout |
| `Alt + -/=` | Resize window |
| `Alt + Tab` | Switch to previous workspace |
| `Alt + Shift + Tab` | Move workspace to next monitor |
| `Ctrl + Alt + M` | Move window to next monitor |
| `Ctrl + Alt + Shift + [` / `]` | Move the workspace one pill left / right |
| `Alt + ~` | Cycle focus to next window in workspace |
| `Alt + Shift + ~` | Cycle focus to previous window in workspace |
| `Ctrl + Alt + Esc` | Focus back and forth between last two windows |
| `Ctrl + Alt + N` | Create new workspace |
| `Ctrl + Alt + D` | Remove current workspace |
| `Ctrl + Alt + R` | Rename current workspace |
| `Ctrl + Alt + O` | Open all configured apps |
| `Ctrl + Alt + 1-5` | Open specific app slot |
| `Ctrl + Alt + -` | Shrink workspace labels |
| `Ctrl + Alt + =` | Grow workspace labels |
| `Alt + Shift + ;` | Enter service mode |
| `Alt-Shift-;` then `n` | Turn the Hub Bar notch gap off/on (screen sharing) |

### Multiple monitors

Each monitor has its own Hub Bar and its own workspaces. A new workspace opens on the monitor you started it from and returns there when AeroSpace starts. `Ctrl + Alt + [` / `]` cycle through the workspaces on the current monitor. `hub monitor move-window` and `hub monitor move-workspace` are the CLI forms of `Ctrl + Alt + M` and `Alt + Shift + Tab`.

### Reordering workspaces

`hub reorder` changes a workspace's slot, so its pill lands where you want it. The workspace takes the ID of the slot right after the one you name. Workspaces to its right shift up one slot, until the first free slot. `Z` (General) never moves. Windows move with their workspace.

## Setup

### Install

```sh
git clone <repo-url> ~/workspace/hub
cd ~/workspace/hub
./scripts/hub install
```

This will:
- Check and optionally install dependencies via Homebrew (aerospace, borders)
- Deploy the AeroSpace config to `~/.aerospace.toml`
- Compile Swift binaries and the independent Hub Hotkeys app
- Install a `hub` shell alias in your shell config
- Deploy Claude Code slash commands to `~/.claude/commands/`

### Start the environment

```sh
hub up
```

Starts AeroSpace, Hub Hotkeys, the Hub Bar, and JankyBorders. Hides the macOS Dock and menu bar for a distraction-free tiled workspace. Hub Hotkeys handles modifier gestures independently and restarts the bar if its UI stops responding: double-tap **Right Shift** toggles fullscreen, service mode (`Alt-Shift-;`) then **n** turns the notch gap off and on (useful while screen sharing), and holding both Shifts shows the cluster overlay.

Grant **Input Monitoring** to `Hub Hotkeys.app` when macOS prompts. If no
prompt appears, enable it in System Settings → Privacy & Security → Input
Monitoring. To request access again or inspect listener health:

```sh
hub hotkeys request-access
hub hotkeys status
```

### Screen Sharing

While Screen Sharing (or another app in `~/.config/hub/passthrough_apps.json`) is the frontmost app, Hub switches AeroSpace to an empty `passthrough` mode and ignores its Shift gestures, so every hotkey goes to the remote Mac. Focus any other app and Hub hotkeys come back. Run Hub on both Macs.

```sh
hub passthrough on|off|toggle|status
```

`ctrl-alt-shift-cmd-p` turns passthrough on by hand, and is the escape key while it is on. The Hub Bar shows a `P` pill while passthrough is active.

### Stop the environment

```sh
hub down
```

Stops all managed services and restores the Dock and menu bar.

### Create a workspace

Press **`Ctrl+Alt+N`** from anywhere to open the new workspace dialog.

Opens a dialog to create a named workspace. Supports picking a git repo (with optional worktree creation), assigning an available workspace key with a direct Alt shortcut, and automatically switching to it with a terminal open at the project path.

CLI alternative: `hub new`

### List workspaces

The Hub Bar displays all workspace labels at all times.

CLI alternative: `hub list` — shows a table of all defined workspaces with their ID, name, path, and root repo.

### Remove a workspace

Press **`Ctrl+Alt+D`** to remove the current workspace (prompts for confirmation).

Removes the workspace from configuration, clears its bar label, and moves any windows to workspace 1. For worktree-backed workspaces, offers to teardown and remove the git worktree.

CLI alternative:
```sh
hub remove        # remove the current workspace (prompts for confirmation)
hub remove A      # remove workspace A
hub remove A -y   # remove without confirmation
```

### Rename a workspace

Press **`Ctrl+Alt+R`** to rename the current workspace.

Opens a dialog to rename the workspace. Updates the Hub Bar label immediately.

CLI alternative:
```sh
hub rename        # rename the current workspace
hub rename A      # rename workspace A
hub reorder 2 --after 4   # move workspace 2 to the slot after 4; workspaces to its right shift up
hub reorder 2 --before 4  # move workspace 2 right before 4
hub reorder 2 --first     # move workspace 2 to slot 1
hub reorder 2 --after 4 --monitor "DELL U2720Q"   # also move it to another monitor
hub reorder left          # move the current workspace one pill left (or: right)
```

### Open apps in a workspace

Press **`Ctrl+Alt+O`** to open all configured apps in the current workspace, or **`Ctrl+Alt+1-5`** for individual app slots.

Opens the apps defined in `~/.config/hub/apps.json` in the current workspace. Skips apps already open on the workspace. New windows are automatically moved to the correct workspace.

Default apps: iTerm2, Safari, VS Code. Edit `~/.config/hub/apps.json` to customize (up to 5 slots).

The Hub Bar shows clickable app icons on the right side — full-size when open on the current workspace, dimmed when not.

CLI alternative:
```sh
hub open           # open all configured apps in current workspace
hub open 1         # open just the first configured app (e.g., iTerm)
hub open 2         # open just the second configured app (e.g., Safari)
hub open 1 --workspace A -- command arg1
hub open 1 --workspace A -- zsh -lc 'command one | command two'
```

The literal `--` separates Hub options from the command argv. Command mode
requires terminal slot 1 and an explicit workspace ID. It always creates a new
terminal. Hub passes every token after `--` without shell reparsing, so shell
operators work only when an explicit shell such as `zsh -lc` receives them.

Hub reports that the terminal runner accepted the request. It does not report
the eventual command exit status. The terminal stays open after the command
finishes and starts an interactive login shell.

### Links from other apps

While Hub is up it is the default browser. A link from any app opens in the slot 2 app of `apps.json`, in a new window on the current workspace.

Sign-in pages are grouped. When an AWS session ends, every tool that needs it (Claude Code, Kiro, Codex, the `aws` CLI) starts its own `aws sso login`, and each one asks for a browser window. Hub opens the first sign-in page in a window and adds the rest to that window as tabs. The window moves to the workspace you are on. The same URL twice within 30 seconds opens once. A window is only reused for 10 minutes, the lifetime of one login.

This tidies the windows. It does not merge the logins: each tool still waits for its own page. Finishing one page does not finish the others.

The groups live in `config/url_groups.json`. To change them, put a file with the same name in `~/.config/hub/`; it replaces the shipped one.

```json
{
  "aws-sso": {
    "match": [
      { "host": "^oidc\\.[a-z0-9-]+\\.amazonaws\\.com(\\.cn)?$", "path": "^/authorize$" },
      { "host": "^device\\.sso\\.[a-z0-9-]+\\.amazonaws\\.com(\\.cn)?$" }
    ],
    "dedupe_seconds": 30,
    "reuse_window_seconds": 600
  }
}
```

`host` and `path` are regular expressions. A URL matches when its host and path match one entry. Only `http` and `https` URLs with a plain host match; a URL with a user name, or with odd characters before the path, is never grouped.

Adding a tab needs a `tab_launch` command in the slot 2 entry of `apps.json`, or in the preset for that app. Hub ships one for Safari. It can use `{url}` and `{window_id}`. Put `{url}` in single quotes, and pass it to the browser as an argument, not inside a script. Without a `tab_launch` command, every page gets its own window, but the 30 second repeat check still applies. If the tab command fails, Hub opens a window, so no URL is lost.

Hub keeps the query and fragment of a URL out of `hub log`, the on-screen HUD and `/tmp/hub_handler.log`, because sign-in and magic-link URLs carry one-time codes there. The browser still gets the whole URL. To check what Hub did with a link, run `hub log` and look for `group`.

## Guiding Principles

- **Keyboard-first**: Everything should be keyboard-only accessible, similar to how AeroSpace is designed for keyboard use, but also usable with the mouse.
- **UI/CLI parity**: Every action available through a GUI dialog or keybinding must also have an equivalent CLI command.
- **Minimal chrome**: Hide the Dock and menu bar. The Hub Bar provides only what's needed.
- **Single command**: `hub up` to start, `hub down` to stop. No manual config needed after install.

## Development

* Worktree development is local and isolated by default. Run `make test-fast` for the stubbed local suite, or `make test-local` to include Swift compile checks.
* Use `./scripts/hub` when checking CLI behavior from a worktree. Do not rely on the installed `hub` alias in `$PATH`.
* Do not run `hub install`, `hub reboot`, `hub up`, or `hub down` for ordinary worktree validation; those commands affect the single running Hub installation on the laptop.
* If you need to test install steps without touching the running Hub, use `HUB_NONINTERACTIVE=1 ./scripts/hub install --no-reload --no-shell-integration --no-launch-services --no-default-browser-change` with isolated `HUB_CONFIG_DIR` / `HUB_RUNTIME_DIR`.
* The AeroSpace config in this repo serves as a template. It gets converted to the actual config file and placed in the right location during `hub install`.
* AeroSpace
  * AeroSpace is configured via `aerospace.toml`
  * See the docs here: https://github.com/nikitabobko/AeroSpace/blob/main/README.md
  * AeroSpace can also be managed at runtime with the `aerospace` cli. (see `aerospace --help`)
* Live integration tests run in CI/PR checks on a dedicated macOS runner. Local runs of `make test-integration` require `HUB_RUN_INTEGRATION=1` and intentionally exercise the installed/running Hub.

## Dependencies

- [AeroSpace](https://github.com/nikitabobko/AeroSpace) - MacOS Spaces alternative for managing workspaces
- [JankyBorders](https://github.com/FelixKratz/JankyBorders) - window borders
- macOS with Homebrew

`hub install` ships prebuilt Swift binaries (`lib/prebuilt/`) for its GUI/CLI
helpers, so Xcode or the Command Line Tools are **not** required for
ordinary installs. If you're changing a `lib/*.swift` source and want to
compile it locally instead, set `HUB_SHOULD_BUILD_SWIFT=1` (requires a local
Swift compiler), then run `scripts/build-swift-prebuilt.sh` and commit the
refreshed `lib/prebuilt/` binaries so `hub install` picks them up for
everyone else.
