#!/usr/bin/env bash
# devsk - shared skills workspace initializer.
#
# Usage:
#   devsk init [PATH]     register the workspace and install the shared skills, rules,
#                         shell helpers, prompt hooks, and skill-recall timer.
#
# The skills checkout used by devsk lives at DEVSK_REPO (default
# ~/.local/share/devsk/skills). Seed it once from a skills repository checkout
# by running `./devsk seed` from inside that checkout, or set DEVSK_REPO to a
# existing checkout before running init.
set -euo pipefail

SELF_NAME="devsk"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DEVSK_HOME="${DATA_HOME}/devsk"
DEVSK_REPO_CONFIG="${DEVSK_REPO:-}"
DEVSK_REPO="${DEVSK_REPO_CONFIG:-${DEVSK_HOME}/skills}"
DEVSK_BIN_DIR="${DEVSK_BIN_DIR:-$HOME/.local/bin}"
SELF_DIR="$(cd -P "$(dirname "$0")/.." && pwd)"

usage() {
  cat <<EOF
Usage: $SELF_NAME init [PATH] [--repo PATH] [--dry-run]
       $SELF_NAME fetch|update [--repo PATH] [--dry-run]
       $SELF_NAME timer start|check|stop SESSION
       $SELF_NAME seed [PATH]
       $SELF_NAME --repo PATH init [WORKSPACE]
init   Install every skill (standard and personal), shared rules, shell helpers,
       timer and prompt hooks into PATH (default: current directory).
       Refresh the selected checkout from its origin and register the workspace.
fetch  Refresh the selected skills checkout from its origin.
update Refresh the checkout, installed skills, and registered workspace rules.
seed   Create one local skills checkout in DEVSK_REPO and install the launcher.

Options:
  --repo PATH   Use PATH as the skills repository checkout (default: \$DEVSK_REPO
                or ${DEVSK_REPO}).
  --dry-run     Show what would be installed without writing files.
  -h, --help    Show this help.

Environment:
  DEVSK_REPO      Path to the skills repository checkout.
  XDG_DATA_HOME   Base data directory (default ~/.local/share).

Examples:
  # Seed devsk once from this skills checkout.
  cd /path/to/skills && ./devsk seed
  # From any workspace, install everything.
  cd /path/to/my/project && devsk init
  # Install into a specific directory with a custom repo location.
  devsk --repo /opt/skills init ~/my-project
EOF
}

# Resolve the skills repository checkout.
# Priority: explicit --repo, DEVSK_REPO, the launcher checkout, then the seed.
resolve_repo() {
  if [[ -n "${DEVSK_REPO_OVERRIDE:-}" ]]; then
    [[ -f "$DEVSK_REPO_OVERRIDE/install.sh" ]] || return 0
    echo "$DEVSK_REPO_OVERRIDE"
    return
  fi
  if [[ -n "$DEVSK_REPO_CONFIG" ]]; then
    [[ -f "$DEVSK_REPO_CONFIG/install.sh" ]] || return 0
    echo "$DEVSK_REPO_CONFIG"
    return
  fi
  if [[ -f "$SELF_DIR/install.sh" ]]; then
    echo "$SELF_DIR"
    return
  fi
  if [[ -f "$DEVSK_REPO/install.sh" ]]; then
    echo "$DEVSK_REPO"
    return
  fi
  echo ""
}

# A snapshot can still install local files, even when it predates Git seeding.
has_origin() {
  [[ -e "$1/.git" ]] && git -C "$1" remote get-url origin >/dev/null 2>&1
}

origin_branch() {
  local repo="$1" branch="$2" tracking
  if [[ "$(git -C "$repo" config --get "branch.$branch.remote" || :)" == origin ]]; then
    tracking=$(git -C "$repo" config --get "branch.$branch.merge" || :)
  else
    tracking=""
  fi
  printf '%s\n' "${tracking:-refs/heads/$branch}"
}

refresh_repo() {
  local repo="$1" branch ref remote_ref tip status
  if ! has_origin "$repo"; then
    printf 'No origin in %s. Using local skills.\n' "$repo" >&2
    return
  fi
  if ! branch=$(git -C "$repo" symbolic-ref --quiet --short HEAD); then
    printf 'Skills checkout is detached at %s. Using local skills.\n' "$repo" >&2
    return
  fi
  ref=$(origin_branch "$repo" "$branch")
  if [[ "$ref" != refs/heads/* ]] || ! git check-ref-format "$ref"; then
    printf 'Invalid origin branch for %s.\n' "$repo" >&2
    return 1
  fi
  if ((dry_run)); then
    printf 'Would fetch %s from origin in %s\n' "$ref" "$repo"
    return
  fi
  remote_ref="refs/remotes/origin/${ref#refs/heads/}"
  git -C "$repo" fetch --no-tags --no-write-fetch-head origin "+$ref:$remote_ref"
  tip=$(git -C "$repo" rev-parse --verify "$remote_ref^{commit}")
  status=$(git -C "$repo" status --porcelain)
  if [[ -n "$status" ]]; then
    printf 'Fetched origin in %s. Keeping local edits and using the current checkout.\n' "$repo" >&2
  elif git -C "$repo" merge-base --is-ancestor "$tip" HEAD; then
    printf 'Skills checkout %s already includes the fetched revision.\n' "$repo"
  else
    git -C "$repo" merge --ff-only "$tip"
  fi
}

copy_skills_repo() {
  local source="$1" target="$2" origin
  if [[ ! -f "$source/install.sh" || ! -d "$source/agent-instructions" ]]; then
    printf 'Not a skills checkout: %s\n' "$source" >&2
    return 1
  fi
  if [[ -e "$target" || -L "$target" ]]; then
    printf 'Cannot seed an existing path: %s\n' "$target" >&2
    return 1
  fi
  mkdir -p "$(dirname "$target")"
  if has_origin "$source"; then
    source=$(cd -P "$source" && pwd)
    origin=$(git -C "$source" remote get-url origin)
    case "$origin" in
      /*|*:*) ;;
      *) origin="$source/$origin" ;;
    esac
    git clone --no-hardlinks -- "$source" "$target"
    git -C "$target" remote set-url origin "$origin"
    # A local branch may track an origin branch with a different name.
    local branch ref
    if branch=$(git -C "$source" symbolic-ref --quiet --short HEAD); then
      ref=$(origin_branch "$source" "$branch")
      git -C "$target" config "branch.$branch.merge" "$ref"
    fi
  else
    mkdir -p "$target"
    (
      cd "$source"
      tar cf - --exclude='.git' --exclude='node_modules' --exclude='__pycache__' \
          --exclude='.pytest_cache' --exclude='*.pyc' . | tar xf - -C "$target"
    )
  fi
  printf 'Seeded skills checkout at %s\n' "$target"
}

run_install() {
  local repo="$1" workspace="$2" dry_run="$3"
  local args=(--all "$workspace" --personal --shell)
  if [[ "$dry_run" == "1" ]]; then args+=(--dry-run); fi
  bash "$repo/install.sh" "${args[@]}"
}

install_command() {
  local repo="$1" destination="$DEVSK_BIN_DIR/devsk" staged
  if ((dry_run)); then
    printf 'Would install devsk at %s\n' "$destination"
    return
  fi
  if [[ -L "$destination" ]] || { [[ -e "$destination" ]] && ! grep -Fxq '# Managed by devsk' "$destination"; }; then
    echo "Existing executable is unmanaged: $destination" >&2
    return 1
  fi
  repo="$(cd -P "$repo" && pwd)"
  mkdir -p "$DEVSK_BIN_DIR"
  staged=$(mktemp "$DEVSK_BIN_DIR/.devsk.XXXXXX")
  {
    printf '#!/usr/bin/env bash\n# Managed by devsk\n'
    printf 'exec %q "$@"\n' "$repo/devsk"
  } > "$staged"
  chmod 755 "$staged"
  mv -f -- "$staged" "$destination"
  printf 'Installed %s\n' "$destination"
}

dry_run=0
workspace=""
repo_override=""

# Parse options that may appear before or after the subcommand.
remaining=()
while (($#)); do
  case "$1" in
    --repo) repo_override="${2:?Expected a checkout path after --repo}"; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; remaining+=("$@"); break ;;
    *) remaining+=("$1"); shift ;;
  esac
done
set -- "${remaining[@]:-}"

cmd="${1:-}"
shift || true

case "$cmd" in
  init|fetch|update)
    workspace="${1:-$PWD}"
    DEVSK_REPO_OVERRIDE="$repo_override"
    repo="$(resolve_repo)"
    if [[ -z "$repo" ]]; then
      echo "error: no skills repository found" >&2
      echo "Set DEVSK_REPO to a skills checkout, or run:" >&2
      echo "  cd /path/to/skills && ./devsk seed" >&2
      echo "then run:" >&2
      echo "  devsk init" >&2
      exit 1
    fi
    refresh_repo "$repo"
    if [[ "$cmd" == init ]]; then
      workspace="$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).expanduser().absolute())' "$workspace")"
      run_install "$repo" "$workspace" "$dry_run"
    elif [[ "$cmd" == update ]]; then
      update_args=(--personal --shell)
      if ((dry_run)); then update_args+=(--dry-run); fi
      bash "$repo/install.sh" "${update_args[@]}"
    fi
    ;;
  seed)
    source="${1:-$PWD}"
    DEVSK_REPO_OVERRIDE="$repo_override"
    target="${DEVSK_REPO_OVERRIDE:-$DEVSK_REPO}"
    if [[ "$target" != /* ]]; then target="$PWD/$target"; fi
    if [[ -f "$target/install.sh" ]] && ! has_origin "$target" && has_origin "$source"; then
      printf 'Using the Git checkout at %s. The earlier local snapshot remains at %s.\n' "$source" "$target"
      target="$source"
    elif [[ ! -f "$target/install.sh" ]]; then
      if ((dry_run)); then
        printf 'Would seed skills repository at %s\n' "$target"
      else
        copy_skills_repo "$source" "$target"
      fi
    fi
    install_command "$target"
    ;;
  timer)
    if ((dry_run)); then echo "Timer commands do not accept --dry-run." >&2; exit 2; fi
    DEVSK_REPO_OVERRIDE="$repo_override"
    repo="$(resolve_repo)"
    [[ -n "$repo" ]] || { echo "No devsk checkout found." >&2; exit 1; }
    exec python3 "$repo/scripts/skill_recall_timer.py" "$@"
    ;;
  install-command)
    install_command "$SELF_DIR"
    ;;
  *)
    usage
    exit 2
    ;;
esac
