#!/bin/zsh
set -euo pipefail

# Locate pacli binary (Finder/GUI launches use a minimal PATH without /usr/local/bin)
if [[ -x "/usr/local/bin/pacli" ]]; then
  PACLI="/usr/local/bin/pacli"
elif [[ -x "/Applications/Prisma Access Agent.app/Contents/Helpers/pacli" ]]; then
  PACLI="/Applications/Prisma Access Agent.app/Contents/Helpers/pacli"
else
  PACLI="$(command -v pacli 2>/dev/null || true)"
fi

NOTIFY=0
STATUS_ONLY=0

for arg in "$@"; do
  case "$arg" in
    --notify) NOTIFY=1 ;;
    --status) STATUS_ONLY=1 ;;
    -h|--help)
      echo "Usage: $(basename "$0") [--notify] [--status]"
      echo "Toggles Prisma Access Agent (pacli) between Enabled and Disabled without admin privileges."
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

notify_user() {
  local title="$1"
  local message="$2"
  if (( NOTIFY )); then
    /usr/bin/osascript -e 'on run argv
      display notification (item 2 of argv) with title (item 1 of argv)
    end run' "$title" "$message" >/dev/null 2>&1 || true
  fi
}

notify_error() {
  local message="$1"
  echo "Error: $message" >&2
  if (( NOTIFY )); then
    /usr/bin/osascript -e 'on run argv
      display alert "Prisma Access Toggle Error" message (item 1 of argv) as critical
    end run' "$message" >/dev/null 2>&1 || true
  fi
}

if [[ -z "$PACLI" || ! -x "$PACLI" ]]; then
  notify_error "Could not find the pacli command-line tool."
  exit 1
fi

status_json="$("$PACLI" status --json 2>&1)" || {
  notify_error "Failed to query pacli status: $status_json"
  exit 1
}

current_state="$(print -r -- "$status_json" | /usr/bin/plutil -extract state raw - 2>/dev/null || true)"

if (( STATUS_ONLY )); then
  echo "Prisma Access Agent state: ${current_state:-Unknown}"
  exit 0
fi

case "${current_state:l}" in
  enabled)
    output="$("$PACLI" disable 2>&1)" || {
      notify_error "Failed to disable Prisma Access Agent: $output"
      exit 1
    }
    new_state="Disabled"
    ;;
  disabled)
    output="$("$PACLI" enable 2>&1)" || {
      notify_error "Failed to enable Prisma Access Agent: $output"
      exit 1
    }
    new_state="Enabled"
    ;;
  *)
    notify_error "Unexpected Prisma Access Agent state: '${current_state:-Unknown}'"
    exit 1
    ;;
esac

echo "Prisma Access Agent is now $new_state."
notify_user "Prisma Access Agent" "Agent is now $new_state"
