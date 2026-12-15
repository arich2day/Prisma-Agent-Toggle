# Prisma Agent Toggle

A lightweight macOS utility to toggle the **Prisma Access Agent** (`pacli`) between **Enabled** and **Disabled** with a single double-click on a Desktop icon—**without requiring administrator privileges**.

## Features

- **No `sudo` / admin rights required** — runs completely under your standard user account.
- **One-click Desktop icon** — installs `Toggle Prisma Access.app` onto your Desktop using the Prisma Access Agent icon.
- **Silent execution with notifications** — runs in the background (`LSUIElement = true`) with no Terminal window or Dock icon, and displays a macOS notification confirming the new state.
- **CLI friendly** — can also be invoked directly from Terminal.

## Requirements

- macOS
- Prisma Access Agent installed (provides `/usr/local/bin/pacli` or `/Applications/Prisma Access Agent.app/Contents/Helpers/pacli`)

## Installation

```zsh
git clone https://github.com/arich2day/Prisma-Agent-Toggle.git
cd Prisma-Agent-Toggle
./install.sh
```

This installs:
- `~/scripts/toggle-pacli.sh` — the standalone toggle script
- `~/Desktop/Toggle Prisma Access.app` — the double-clickable Desktop app

## Usage

### Desktop Icon
Double-click **Toggle Prisma Access** on your Desktop to toggle Prisma Access Agent on or off.

### Terminal
```zsh
~/scripts/toggle-pacli.sh          # Toggle between Enabled and Disabled
~/scripts/toggle-pacli.sh --status # Print current agent state without toggling
~/scripts/toggle-pacli.sh --notify # Toggle and show a macOS notification
```

## How It Works

1. Queries `pacli status --json` and parses the `state` field using macOS's built-in `/usr/bin/plutil`.
2. Runs `pacli disable` if currently `Enabled`, or `pacli enable` if currently `Disabled`.
3. Reports the new state to stdout and (when run via the Desktop app or `--notify`) displays a macOS notification.

## Uninstall

```zsh
./install.sh --uninstall
```
