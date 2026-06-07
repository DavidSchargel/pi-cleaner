#!/usr/bin/env bash

# pi-cleaner.sh
# ------------------------------------------------------------
# Interactive cleaner for .pi cache folders.
#
# What it does:
#  1) Find and optionally delete every .pi/readcache directory.
#  2) Find and optionally delete every empty .pi directory.
#
# The second phase runs after deletions from the first phase so newly
# emptied .pi directories become eligible for cleanup in the same run.
# ------------------------------------------------------------

# Exit on setup errors (undefined vars / command failures) while keeping the
# interactive loops robust; non-interactive mode should fail fast on invalid state.
set -euo pipefail

# ANSI color codes for styled terminal output
COLOR_RESET="\033[0m"
COLOR_BOLD="\033[1m"
COLOR_CYAN="\033[36m"
COLOR_GREEN="\033[32m"
COLOR_YELLOW="\033[33m"
COLOR_RED="\033[31m"
COLOR_MAGENTA="\033[35m"

# Runtime state/config defaults
# Default search directory can be overridden by passing a path argument.
SEARCH_ROOT="/Users/david/Developer"
# When true, no deletions are performed.
DRY_RUN=false
# When true, interactive prompts are skipped for remaining matches in the phase.
DELETE_ALL=false

# Helper to print usage instructions
print_usage() {
    cat << EOF
${COLOR_BOLD}Usage:${COLOR_RESET} $(basename "$0") [options] [search_root_directory]

${COLOR_BOLD}Options:${COLOR_RESET}
  ${COLOR_CYAN}-d, --dry-run${COLOR_RESET}     Search and display matches without prompting or deleting.
  ${COLOR_CYAN}-h, --help${COLOR_RESET}        Show this help message and exit.

${COLOR_BOLD}Arguments:${COLOR_RESET}
  ${COLOR_CYAN}search_root${COLOR_RESET}       The directory to search under (defaults to: /Users/david/Developer).

${COLOR_BOLD}Interactive Commands:${COLOR_RESET}
  ${COLOR_GREEN}y (yes)${COLOR_RESET}           Delete the current directory.
  ${COLOR_YELLOW}n (no)${COLOR_RESET}            Skip the current directory.
  ${COLOR_MAGENTA}a (all)${COLOR_RESET}           Delete the current and all remaining directories in this phase without prompting.
  ${COLOR_RED}q (quit)${COLOR_RESET}          Abort and exit.
EOF
}

# Parse options and optional positional argument.
while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        -*)
            echo -e "${COLOR_RED}Error: Unknown option $1${COLOR_RESET}" >&2
            print_usage >&2
            exit 1
            ;;
        *)
            SEARCH_ROOT="$1"
            shift
            ;;
    esac
done

# Resolve and validate the search root before any destructive work.
if [[ ! -d "$SEARCH_ROOT" ]]; then
    echo -e "${COLOR_RED}Error: Directory '$SEARCH_ROOT' does not exist.${COLOR_RESET}" >&2
    exit 1
fi
SEARCH_ROOT=$(cd "$SEARCH_ROOT" && pwd)

# Welcome banner
printf '%b' "${COLOR_CYAN}${COLOR_BOLD}======================================================================${COLOR_RESET}\n"
printf '%b' "${COLOR_CYAN}${COLOR_BOLD}            .pi/readcache & Empty .pi Interactive Cleaner             ${COLOR_RESET}\n"
printf '%b' "${COLOR_CYAN}${COLOR_BOLD}======================================================================${COLOR_RESET}\n"
printf 'Search Directory : %b%s%b\n' "${COLOR_YELLOW}" "$SEARCH_ROOT" "${COLOR_RESET}"
if [ "$DRY_RUN" = true ]; then
    printf '%b\n' "Mode             : ${COLOR_GREEN}${COLOR_BOLD}DRY RUN${COLOR_RESET} (No changes will be made)"
fi
printf '%b' "${COLOR_CYAN}----------------------------------------------------------------------${COLOR_RESET}\n\n"

# ==========================================
# PHASE 1: Clean '.pi/readcache' directories
# ==========================================
printf '%b\n' "${COLOR_BOLD}${COLOR_CYAN}--- Phase 1: Cleaning '.pi/readcache' Folders ---${COLOR_RESET}"
printf '%b' "Searching for '.pi/readcache' directories... \r"

# Collect all candidate '.pi/readcache' folders as a NUL-delimited stream
# so spaces in paths are handled safely.
READCACHE_MATCHES=()
while IFS= read -r -d '' dir; do
    READCACHE_MATCHES+=("$dir")
done < <(find "$SEARCH_ROOT" -type d -path '*/.pi/readcache' -print0 2>/dev/null)

NUM_READCACHE=${#READCACHE_MATCHES[@]}
DELETED_READCACHE=0
SKIPPED_READCACHE=0

if [[ $NUM_READCACHE -eq 0 ]]; then
    printf '%b\n' "${COLOR_GREEN}No '.pi/readcache' folders found. Clean! ✨${COLOR_RESET}\n"
else
    printf '%b\n' "Found ${COLOR_BOLD}${NUM_READCACHE}${COLOR_RESET} '.pi/readcache' folder(s).\n"

    COUNT=0
    for dir in "${READCACHE_MATCHES[@]}"; do
        COUNT=$((COUNT + 1))

        # Safety Check: validate the exact target path layout before deletion.
        if [[ "$dir" != */.pi/readcache ]]; then
            printf '%b\n' "${COLOR_RED}Safety Skip: Path '$dir' does not match the target pattern.*${COLOR_RESET}"
            continue
        fi

        # Candidate can disappear between find and action; skip stale entries.
        if [[ ! -d "$dir" ]]; then
            continue
        fi

        SIZE_INFO=$(du -sh "$dir" 2>/dev/null || echo "unknown size")
        DIR_SIZE=$(echo "$SIZE_INFO" | awk '{print $1}')
        FILE_COUNT=$(find "$dir" -type f 2>/dev/null | wc -l | tr -d ' ')

        printf '%b\n' "${COLOR_BOLD}[$COUNT/$NUM_READCACHE]${COLOR_RESET} Folder: ${COLOR_CYAN}${dir}${COLOR_RESET}"
        printf '      Size: %b%s%b | Files: %b%s%b\n' "${COLOR_YELLOW}" "$DIR_SIZE" "${COLOR_RESET}" "${COLOR_YELLOW}" "$FILE_COUNT" "${COLOR_RESET}"

        if [ "$DRY_RUN" = true ]; then
            printf '%b\n' "      ${COLOR_GREEN}Dry-run: skipping deletion.${COLOR_RESET}\n"
            SKIPPED_READCACHE=$((SKIPPED_READCACHE + 1))
            continue
        fi

        if [ "$DELETE_ALL" = true ]; then
            printf '%b' "      Deleting... "
            rm -rf "$dir"
            printf '%b\n' "${COLOR_GREEN}Deleted.${COLOR_RESET}\n"
            DELETED_READCACHE=$((DELETED_READCACHE + 1))
            continue
        fi

        while true; do
            printf '%b' "      Delete this folder? [${COLOR_GREEN}y${COLOR_RESET}]es / [${COLOR_YELLOW}n${COLOR_RESET}]o / [${COLOR_MAGENTA}a${COLOR_RESET}]ll / [${COLOR_RED}q${COLOR_RESET}]uit: "
            if ! read -r choice; then
                choice="q"
            fi
            case "$choice" in
                [yY]* )
                    printf '%b' "      Deleting... "
                    rm -rf "$dir"
                    printf '%b\n' "${COLOR_GREEN}Deleted.${COLOR_RESET}"
                    DELETED_READCACHE=$((DELETED_READCACHE + 1))
                    break
                    ;;
                [nN]* )
                    printf '%b\n' "      ${COLOR_YELLOW}Skipped.${COLOR_RESET}\n"
                    SKIPPED_READCACHE=$((SKIPPED_READCACHE + 1))
                    break
                    ;;
                [aA]* )
                    printf '%b\n' "      ${COLOR_MAGENTA}Switching to delete-all mode.${COLOR_RESET}"
                    printf '%b' "      Deleting current folder... "
                    rm -rf "$dir"
                    printf '%b\n' "${COLOR_GREEN}Deleted.${COLOR_RESET}"
                    DELETE_ALL=true
                    DELETED_READCACHE=$((DELETED_READCACHE + 1))
                    break
                    ;;
                [qQ]* )
                    printf '%b\n' "\n${COLOR_RED}Operation aborted by user. Exiting.${COLOR_RESET}"
                    exit 0
                    ;;
                * )
                    printf '%b\n' "      ${COLOR_RED}Invalid choice. Please type y, n, a, or q.${COLOR_RESET}"
                    ;;
            esac
        done
    done
fi

# ==========================================
# PHASE 2: Clean empty '.pi' directories
# ==========================================
printf '%b\n' "${COLOR_BOLD}${COLOR_CYAN}--- Phase 2: Cleaning Empty '.pi' Folders ---${COLOR_RESET}"
printf '%b' "Searching for empty '.pi' directories... \r"

EMPTY_PI_MATCHES=()
# Using -depth ensures deeper '.pi' directories are considered before parents.
while IFS= read -r -d '' dir; do
    if [[ -d "$dir" ]]; then
        # Candidate is only valid if it is currently empty.
        if [[ -z "$(ls -A "$dir" 2>/dev/null)" ]]; then
            EMPTY_PI_MATCHES+=("$dir")
        fi
    fi
done < <(find "$SEARCH_ROOT" -depth -type d -name ".pi" -print0 2>/dev/null)

NUM_EMPTY_PI=${#EMPTY_PI_MATCHES[@]}
DELETED_EMPTY_PI=0
SKIPPED_EMPTY_PI=0

if [[ $NUM_EMPTY_PI -eq 0 ]]; then
    printf '%b\n' "${COLOR_GREEN}No empty '.pi' folders found. Clean! ✨${COLOR_RESET}\n"
else
    printf '%b\n' "Found ${COLOR_BOLD}${NUM_EMPTY_PI}${COLOR_RESET} empty '.pi' folder(s).\n"

    COUNT=0
    for dir in "${EMPTY_PI_MATCHES[@]}"; do
        COUNT=$((COUNT + 1))

        # Safety Check: target must end with .pi.
        if [[ "$dir" != */.pi ]]; then
            printf '%b\n' "${COLOR_RED}Safety Skip: Path '$dir' does not match the target pattern.*${COLOR_RESET}"
            continue
        fi

        # Double-check status before deletion; concurrent changes can invalidate entries.
        if [[ ! -d "$dir" ]]; then
            continue
        fi
        if [[ ! -z "$(ls -A "$dir" 2>/dev/null)" ]]; then
            continue
        fi

        printf '%b\n' "${COLOR_BOLD}[$COUNT/$NUM_EMPTY_PI]${COLOR_RESET} Folder: ${COLOR_CYAN}${dir}${COLOR_RESET} (Empty)"

        if [ "$DRY_RUN" = true ]; then
            printf '%b\n' "      ${COLOR_GREEN}Dry-run: skipping deletion.${COLOR_RESET}\n"
            SKIPPED_EMPTY_PI=$((SKIPPED_EMPTY_PI + 1))
            continue
        fi

        if [ "$DELETE_ALL" = true ]; then
            printf '%b' "      Deleting... "
            rm -rf "$dir"
            printf '%b\n' "${COLOR_GREEN}Deleted.${COLOR_RESET}"
            DELETED_EMPTY_PI=$((DELETED_EMPTY_PI + 1))
            continue
        fi

        while true; do
            printf '%b' "      Delete this empty folder? [${COLOR_GREEN}y${COLOR_RESET}]es / [${COLOR_YELLOW}n${COLOR_RESET}]o / [${COLOR_MAGENTA}a${COLOR_RESET}]ll / [${COLOR_RED}q${COLOR_RESET}]uit: "
            if ! read -r choice; then
                choice="q"
            fi
            case "$choice" in
                [yY]* )
                    printf '%b' "      Deleting... "
                    rm -rf "$dir"
                    printf '%b\n' "${COLOR_GREEN}Deleted.${COLOR_RESET}"
                    DELETED_EMPTY_PI=$((DELETED_EMPTY_PI + 1))
                    break
                    ;;
                [nN]* )
                    printf '%b\n' "      ${COLOR_YELLOW}Skipped.${COLOR_RESET}\n"
                    SKIPPED_EMPTY_PI=$((SKIPPED_EMPTY_PI + 1))
                    break
                    ;;
                [aA]* )
                    printf '%b\n' "      ${COLOR_MAGENTA}Switching to delete-all mode.${COLOR_RESET}"
                    printf '%b' "      Deleting current folder... "
                    rm -rf "$dir"
                    printf '%b\n' "${COLOR_GREEN}Deleted.${COLOR_RESET}"
                    DELETE_ALL=true
                    DELETED_EMPTY_PI=$((DELETED_EMPTY_PI + 1))
                    break
                    ;;
                [qQ]* )
                    printf '%b\n' "\n${COLOR_RED}Operation aborted by user. Exiting.${COLOR_RESET}"
                    exit 0
                    ;;
                * )
                    printf '%b\n' "      ${COLOR_RED}Invalid choice. Please type y, n, a, or q.${COLOR_RESET}"
                    ;;
            esac
        done
    done
fi

# ==========================================
# FINAL SUMMARY
# ==========================================
printf '%b\n' "${COLOR_GREEN}${COLOR_BOLD}======================================================================${COLOR_RESET}"
printf '%b\n' "${COLOR_GREEN}${COLOR_BOLD}                          Cleanup Finished!                           ${COLOR_RESET}"
printf '%b\n' "${COLOR_GREEN}${COLOR_BOLD}======================================================================${COLOR_RESET}"
printf '%b\n' "${COLOR_BOLD}Phase 1: '.pi/readcache' Folders${COLOR_RESET}"
printf '%b\n' "  Found   : ${COLOR_BOLD}${NUM_READCACHE}${COLOR_RESET}"
printf '%b\n' "  Deleted : ${COLOR_GREEN}${COLOR_BOLD}${DELETED_READCACHE}${COLOR_RESET}"
printf '%b\n' "  Skipped : ${COLOR_YELLOW}${COLOR_BOLD}${SKIPPED_READCACHE}${COLOR_RESET}"
printf '%b\n' "${COLOR_BOLD}Phase 2: Empty '.pi' Folders${COLOR_RESET}"
printf '%b\n' "  Found   : ${COLOR_BOLD}${NUM_EMPTY_PI}${COLOR_RESET}"
printf '%b\n' "  Deleted : ${COLOR_GREEN}${COLOR_BOLD}${DELETED_EMPTY_PI}${COLOR_RESET}"
printf '%b\n' "  Skipped : ${COLOR_YELLOW}${COLOR_BOLD}${SKIPPED_EMPTY_PI}${COLOR_RESET}"
printf '%b\n' "${COLOR_GREEN}${COLOR_BOLD}======================================================================${COLOR_RESET}"
