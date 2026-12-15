# Prisma Agent Toggle

A lightweight **macOS & Windows** utility to toggle the **Prisma Access Agent** (`pacli`) between **Enabled** and **Disabled** with a single double-click on a Desktop icon—**without requiring administrator privileges**.

## Features

- **No admin rights required** — runs completely under your standard user account on both macOS and Windows.
- **One-click Desktop icon** — creates `Toggle Prisma Access` on your Desktop using the Prisma Access Agent icon.
- **Silent execution with native notifications** — runs cleanly in the background and shows a native macOS Notification Center alert or Windows toast notification confirming the new state.
- **CLI friendly** — can also be invoked directly from Terminal or PowerShell.

## Requirements

- **macOS** or **Windows 10/11**
- **Prisma Access Agent** installed (`pacli` / `pacli.exe`)

---

## Installation

### Windows (Fastest — One-Liner)

Open **PowerShell** (no admin required) and run:

```powershell
irm https://raw.githubusercontent.com/arich2day/Prisma-Agent-Toggle/main/install.ps1 | iex
```

Or if you cloned / downloaded this repo as a ZIP, simply **double-click `install-windows.cmd`** (handles PowerShell execution policy automatically).

This installs:
- `%USERPROFILE%\scripts\toggle-pacli.ps1` — the standalone toggle script
- `Desktop\Toggle Prisma Access.lnk` — the double-clickable Desktop shortcut (supports OneDrive-redirected Desktops)

### macOS

```zsh
git clone https://github.com/arich2day/Prisma-Agent-Toggle.git
cd Prisma-Agent-Toggle
./install.sh
```

This installs:
- `~/scripts/toggle-pacli.sh` — the standalone toggle script
- `~/Desktop/Toggle Prisma Access.app` — the double-clickable Desktop app

---

## Usage

### Desktop Icon (macOS & Windows)
Double-click **Toggle Prisma Access** on your Desktop to toggle Prisma Access Agent on or off.

### Terminal (macOS)
```zsh
~/scripts/toggle-pacli.sh          # Toggle between Enabled and Disabled
~/scripts/toggle-pacli.sh --status # Print current agent state without toggling
~/scripts/toggle-pacli.sh --notify # Toggle and show a macOS notification
```

### PowerShell (Windows)
```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\scripts\toggle-pacli.ps1"          # Toggle between Enabled and Disabled
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\scripts\toggle-pacli.ps1" -Status  # Print current agent state without toggling
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\scripts\toggle-pacli.ps1" -Notify  # Toggle and show a Windows notification
```

---

## How It Works

1. Queries `pacli status --json` and parses the `state` field using built-in OS tools (`/usr/bin/plutil` on macOS, `ConvertFrom-Json` on Windows).
2. Runs `pacli disable` if currently `Enabled`, or `pacli enable` if currently `Disabled`.
3. Reports the new state to stdout and displays a native OS notification when launched from the Desktop icon (or with `--notify` / `-Notify`).

---

## Uninstall

### Windows
```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall
```
*(Or run `install-windows.cmd --uninstall`, or simply delete `%USERPROFILE%\scripts\toggle-pacli.ps1` and `Toggle Prisma Access` from your Desktop.)*

### macOS
```zsh
./install.sh --uninstall
```
