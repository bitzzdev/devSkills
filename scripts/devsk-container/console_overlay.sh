#!/usr/bin/env bash
# devsk console overlay - top-right status panel during container execution
#
# Usage:
#   devsk_console_start <title>    # Start the overlay in background
#   devsk_console_update <msg>     # Update the status message
#   devsk_console_stop             # Stop the overlay
#   devsk_console_toggle           # Toggle hide/show
#
# The overlay appears at the top-right corner of the terminal.
# Toggle visibility with the DEVSK_CONSOLE_HIDE env var or signal.

set -euo pipefail

# Standalone notify function (also available when sourced from devsk)
notify() {
  local type="$1"
  local msg="$2"
  case "$type" in
    info)    echo -e "[36m[INFO][0m $msg" ;;
    success) echo -e "[32m[✓][0m $msg" ;;
    warning) echo -e "[33m[⚠][0m $msg" ;;
    error)   echo -e "[31m[✗][0m $msg" ;;
    banner)  echo -e "[1;34m===[0m $msg [1;34m===[0m" ;;
  esac
}

CONSOLE_DIR="${HOME}/.local/share/devsk/console"
CONSOLE_PID_FILE="${CONSOLE_DIR}/console.pid"
CONSOLE_MSG_FILE="${CONSOLE_DIR}/console.msg"
CONSOLE_HIDE_FILE="${CONSOLE_DIR}/console.hide"
CONSOLE_TITLE_FILE="${CONSOLE_DIR}/console.title"

mkdir -p "${CONSOLE_DIR}"

cmd="${1:-}"
shift || true

case "$cmd" in
  start)
    title="${1:-devsk container}"
    echo "$title" > "${CONSOLE_TITLE_FILE}"
    echo "running" > "${CONSOLE_MSG_FILE}"
    rm -f "${CONSOLE_HIDE_FILE}"
    
    # Start background overlay loop
    (
      while true; do
        if [[ -f "${CONSOLE_HIDE_FILE}" ]]; then
          # Hidden - just wait
          sleep 1
          continue
        fi
        
        title=$(cat "${CONSOLE_TITLE_FILE}" 2>/dev/null || echo "devsk")
        msg=$(cat "${CONSOLE_MSG_FILE}" 2>/dev/null || echo "idle")
        
        # Get terminal dimensions
        cols=$(tput cols 2>/dev/null || echo 80)
        lines=$(tput lines 2>/dev/null || echo 24)
        
        # Calculate position: top-right corner
        # Box width: 40 chars, positioned at right edge
        box_width=40
        start_col=$(( cols - box_width - 2 ))
        if [[ $start_col -lt 1 ]]; then
          start_col=1
        fi
        
        # Move cursor and draw box
        printf "\033[2;${start_col}H"  # row 2, calculated col
        printf "\033[34m\033[1m┌%s┐\033[0m" "$(printf '%*s' $((box_width)) '' | tr ' ' '─')"
        printf "\033[3;${start_col}H"
        printf "\033[34m│\033[0m \033[37m\033[1m%-*s\033[0m \033[34m│\033[0m" $((box_width - 2)) "$title"
        printf "\033[4;${start_col}H"
        printf "\033[34m├%s┤\033[0m" "$(printf '%*s' $((box_width)) '' | tr ' ' '─')"
        printf "\033[5;${start_col}H"
        printf "\033[34m│\033[0m \033[33m%-*s\033[0m \033[34m│\033[0m" $((box_width - 2)) "$msg"
        printf "\033[6;${start_col}H"
        printf "\033[34m└%s┘\033[0m" "$(printf '%*s' $((box_width)) '' | tr ' ' '─')"
        printf "\033[37m\033[2m[h: hide console]\033[0m"
        
        sleep 1
      done
    ) &
    echo $! > "${CONSOLE_PID_FILE}"
    notify success "Console overlay started (top-right)"
    ;;
    
  update)
    msg="${1:-}"
    echo "$msg" > "${CONSOLE_MSG_FILE}"
    ;;
    
  stop)
    if [[ -f "${CONSOLE_PID_FILE}" ]]; then
      pid=$(cat "${CONSOLE_PID_FILE}")
      kill "$pid" 2>/dev/null || true
      rm -f "${CONSOLE_PID_FILE}"
    fi
    # Clear the overlay from screen
    cols=$(tput cols 2>/dev/null || echo 80)
    box_width=40
    start_col=$(( cols - box_width - 2 ))
    if [[ $start_col -lt 1 ]]; then start_col=1; fi
    for row in 2 3 4 5 6; do
      printf "\033[${row};${start_col}H"
      printf '%*s' $((box_width + 2)) ''
    done
    rm -f "${CONSOLE_HIDE_FILE}"
    notify success "Console overlay stopped"
    ;;
    
  toggle|hide|show)
    if [[ -f "${CONSOLE_HIDE_FILE}" ]]; then
      rm -f "${CONSOLE_HIDE_FILE}"
      notify success "Console overlay shown"
    else
      touch "${CONSOLE_HIDE_FILE}"
      notify warning "Console overlay hidden"
    fi
    ;;
    
  *)
    echo "Usage: devsk_console <start|update|stop|toggle|hide|show> [msg]"
    exit 2
    ;;
esac
