#!/usr/bin/env bash
#
# link_zenith_dev.sh — wire a git repo to its zenith project's dev tooling.
#
# Zenith keeps per-project agent tooling (AGENTS.md, skills/) in a project
# directory outside the repo, named <UTC_STAMP>-<slugified-brief>. Tools look
# for that tooling at fixed paths inside the repo, so the repo needs symlinks
# pointing out to the store.
#
# Those links are machine-specific: the store path differs per OS and the slug
# changes whenever a new zenith project is created for the same repo. Hardcoding
# either into a repo produces dangling links on the next machine. This script
# resolves both at runtime instead, and keeps the links out of git by writing
# ignore rules to .git/info/exclude — local to the clone, never committed — so
# the published repo stays free of zenith references.
#
# Usage:
#   link_zenith_dev.sh [OPTIONS] [REPO_DIR]
#
# Options:
#   -p, --project SLUG  zenith project slug, or a unique substring of one
#   -l, --list          list projects in the store, newest first, and exit
#   -s, --status        report the repo's current link state and exit
#   -u, --unlink        remove the links this script creates
#   -n, --dry-run       report intended actions without changing anything
#   -f, --force         replace existing regular files, not just symlinks
#       --no-exclude    skip writing ignore rules to .git/info/exclude
#   -h, --help          show this help and exit
#
# Environment:
#   ZENITH_HOME     override store discovery with an explicit store path
#   ZENITH_PROJECT  default project slug when --project is not given
#
# Project resolution order: --project, then $ZENITH_PROJECT, then the slug
# cached in .git/zenith-link by a previous run, then a unique case-insensitive
# match of the repo's directory name against the available slugs. Ambiguous or
# absent matches fail with the candidate list rather than guessing.
#
# Exit codes: 0 ok, 1 usage error, 2 store or project unresolved,
#             3 filesystem conflict requiring --force.

set -euo pipefail

# ===== Constants =====

# Candidate store roots, tried in order; first one holding projects/ wins.
readonly DEFAULT_STORE_PATHS="
$HOME/.local/share/zenith
$HOME/.zenith
"

# Links to create, as "repo_relative_path:store_relative_target".
readonly LINK_SPECS="
AGENTS.md:AGENTS.md
.agents/skills:skills
.claude/skills:skills
.codex/skills:skills
"

# Marker file caching the resolved slug. Lives inside .git, so it is never
# tracked and never needs an ignore rule of its own.
readonly MARKER_RELPATH=".git/zenith-link"

readonly EXCLUDE_RELPATH=".git/info/exclude"
readonly EXCLUDE_HEADER="# zenith dev tooling links (local only, machine-specific)"

# Count of links touched by the last apply_links / remove_links call. A global
# keeps their progress output on stdout, which command substitution would eat.
CHANGED_COUNT=0

# ===== Logging =====

log_info() { printf '   %s\n' "$*"; }
log_step() { printf '── %s\n' "$*"; }
log_ok() { printf '✅ %s\n' "$*"; }
log_warn() { printf '⚠️  WARNING: %s\n' "$*" >&2; }
log_error() { printf '❌ ERROR: %s\n' "$*" >&2; }

die() {
    local code="$1"
    shift
    log_error "$*"
    exit "$code"
}

usage() {
    sed -n '3,45p' "$0" | sed 's/^# \{0,1\}//'
}

# ===== Store and project resolution =====

# Print the zenith store root, or fail if none of the candidates exist.
resolve_store() {
    if [ -n "${ZENITH_HOME:-}" ]; then
        [ -d "$ZENITH_HOME/projects" ] ||
            die 2 "ZENITH_HOME=$ZENITH_HOME has no projects/ directory."
        printf '%s\n' "$ZENITH_HOME"
        return 0
    fi

    local candidate
    while IFS= read -r candidate; do
        [ -n "$candidate" ] || continue
        if [ -d "$candidate/projects" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done <<EOF
$DEFAULT_STORE_PATHS
EOF

    die 2 "No zenith store found. Set ZENITH_HOME to the store path."
}

# Print project slugs that contain a .zenith directory, newest first.
list_projects() {
    local store="$1"
    local path
    # ─── Slugs are UTC-timestamp prefixed, so a reverse lexical sort of the
    #     basenames is chronological by creation and fully deterministic ───
    for path in "$store"/projects/*/; do
        path="${path%/}"
        [ -d "$path/.zenith" ] || continue
        printf '%s\n' "${path##*/}"
    done | sort -r
}

# Normalize a string for fuzzy matching: lowercase, alphanumerics only.
normalize() {
    printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cd '[:alnum:]'
}

# Print the single slug matching $2, or fail listing the candidates.
match_project() {
    local store="$1" needle="$2"
    local normalized_needle
    normalized_needle="$(normalize "$needle")"
    [ -n "$normalized_needle" ] ||
        die 2 "Cannot match an empty project name."

    local slug matches="" count=0
    while IFS= read -r slug; do
        [ -n "$slug" ] || continue
        # ─── Exact slug wins outright over any substring match ───
        if [ "$slug" = "$needle" ]; then
            printf '%s\n' "$slug"
            return 0
        fi
        case "$(normalize "$slug")" in
        *"$normalized_needle"*)
            matches="${matches}${slug}"$'\n'
            count=$((count + 1))
            ;;
        esac
    done <<EOF
$(list_projects "$store")
EOF

    if [ "$count" -eq 1 ]; then
        printf '%s' "$matches"
        return 0
    fi

    if [ "$count" -eq 0 ]; then
        log_error "No zenith project matches '$needle'. Available:"
    else
        log_error "'$needle' matches $count zenith projects:"
        printf '%s' "$matches" >&2
        die 2 "Disambiguate with --project SLUG."
    fi
    list_projects "$store" >&2
    exit 2
}

# Print the resolved slug for a repo, consulting each source in priority order.
resolve_project() {
    local store="$1" repo="$2" requested="$3"

    if [ -n "$requested" ]; then
        match_project "$store" "$requested"
        return 0
    fi

    if [ -n "${ZENITH_PROJECT:-}" ]; then
        match_project "$store" "$ZENITH_PROJECT"
        return 0
    fi

    # ─── A previous run's choice, so re-linking stays stable ───
    local marker="$repo/$MARKER_RELPATH"
    if [ -f "$marker" ]; then
        local cached
        cached="$(tr -d '[:space:]' <"$marker")"
        if [ -n "$cached" ] && [ -d "$store/projects/$cached/.zenith" ]; then
            printf '%s\n' "$cached"
            return 0
        fi
        log_warn "Cached project '$cached' is gone from the store; re-matching."
    fi

    # ─── Fall back to the repo directory name, e.g. uBench -> ubench ───
    match_project "$store" "${repo##*/}"
}

# ===== Link management =====

# Report the state of one link: ok, stale, wrong, conflict, or absent.
link_state() {
    local path="$1" want="$2"
    if [ -L "$path" ]; then
        local actual
        actual="$(readlink "$path")"
        if [ "$actual" = "$want" ]; then
            [ -e "$path" ] && printf 'ok\n' || printf 'stale\n'
        else
            printf 'wrong\n'
        fi
    elif [ -e "$path" ]; then
        printf 'conflict\n'
    else
        printf 'absent\n'
    fi
}

# Create or repair every link for the resolved project, setting CHANGED_COUNT.
apply_links() {
    local repo="$1" zenith_dir="$2" dry_run="$3" force="$4"
    local spec relpath target path want state
    CHANGED_COUNT=0

    while IFS= read -r spec; do
        [ -n "$spec" ] || continue
        relpath="${spec%%:*}"
        target="${spec##*:}"
        path="$repo/$relpath"
        want="$zenith_dir/$target"

        if [ ! -e "$want" ]; then
            log_warn "Target missing, skipping $relpath -> $want"
            continue
        fi

        state="$(link_state "$path" "$want")"
        case "$state" in
        ok)
            log_info "ok       $relpath"
            continue
            ;;
        conflict)
            if [ "$force" -ne 1 ]; then
                die 3 "$relpath is a real file, not a link. Use --force to replace it."
            fi
            log_warn "Replacing regular file $relpath (--force)"
            ;;
        stale) log_info "repair   $relpath (was dangling)" ;;
        wrong) log_info "repoint  $relpath (was $(readlink "$path"))" ;;
        absent) log_info "create   $relpath" ;;
        esac

        CHANGED_COUNT=$((CHANGED_COUNT + 1))
        [ "$dry_run" -eq 1 ] && continue

        mkdir -p "$(dirname "$path")"
        rm -rf "$path"
        ln -sfn "$want" "$path"
    done <<EOF
$LINK_SPECS
EOF
}

# Remove only paths that are symlinks into the store, never real files.
# Sets CHANGED_COUNT to the number removed.
remove_links() {
    local repo="$1" dry_run="$2"
    local spec relpath path
    CHANGED_COUNT=0

    while IFS= read -r spec; do
        [ -n "$spec" ] || continue
        relpath="${spec%%:*}"
        path="$repo/$relpath"
        if [ -L "$path" ]; then
            log_info "unlink   $relpath"
            CHANGED_COUNT=$((CHANGED_COUNT + 1))
            [ "$dry_run" -eq 1 ] || rm -f "$path"
        elif [ -e "$path" ]; then
            log_warn "Leaving $relpath alone: a real file, not a link."
        fi
    done <<EOF
$LINK_SPECS
EOF
}

# Add the link paths to .git/info/exclude, which is local to the clone.
write_exclude() {
    local repo="$1" dry_run="$2"
    local exclude="$repo/$EXCLUDE_RELPATH"
    local spec relpath rule pending=""

    while IFS= read -r spec; do
        [ -n "$spec" ] || continue
        relpath="${spec%%:*}"
        rule="/$relpath"
        # ─── Skip rules already honored, wherever they are configured ───
        if git -C "$repo" check-ignore -q "$relpath" 2>/dev/null; then
            continue
        fi
        if [ -f "$exclude" ] && grep -qxF "$rule" "$exclude"; then
            continue
        fi
        pending="${pending}${rule}"$'\n'
    done <<EOF
$LINK_SPECS
EOF

    if [ -z "$pending" ]; then
        log_info "ignore rules already in place"
        return 0
    fi

    log_info "adding ignore rules to $EXCLUDE_RELPATH:"
    printf '%s' "$pending" | sed 's/^/            /'
    [ "$dry_run" -eq 1 ] && return 0

    mkdir -p "$(dirname "$exclude")"
    {
        printf '\n%s\n' "$EXCLUDE_HEADER"
        printf '%s' "$pending"
    } >>"$exclude"
}

# Print a per-link status table for an already-linked repo.
report_status() {
    local repo="$1" store="$2"
    local slug zenith_dir spec relpath path want state

    if ! slug="$(resolve_project "$store" "$repo" "" 2>/dev/null)"; then
        log_warn "No zenith project resolved for this repo."
        slug=""
    fi

    if [ -n "$slug" ]; then
        log_info "project  $slug"
        zenith_dir="$store/projects/$slug/.zenith"
    else
        zenith_dir=""
    fi

    while IFS= read -r spec; do
        [ -n "$spec" ] || continue
        relpath="${spec%%:*}"
        path="$repo/$relpath"
        want=""
        [ -n "$zenith_dir" ] && want="$zenith_dir/${spec##*:}"
        state="$(link_state "$path" "$want")"
        printf '   %-9s %-16s %s\n' "$state" "$relpath" \
            "$([ -L "$path" ] && readlink "$path" || true)"
    done <<EOF
$LINK_SPECS
EOF
}

# ===== Entry point =====

main() {
    local requested_project="" repo_arg=""
    local do_list=0 do_status=0 do_unlink=0
    local dry_run=0 force=0 write_ignore=1

    # ─── Parse arguments ───
    while [ "$#" -gt 0 ]; do
        case "$1" in
        -p | --project)
            [ "$#" -ge 2 ] || die 1 "--project needs a value."
            requested_project="$2"
            shift 2
            ;;
        -l | --list)
            do_list=1
            shift
            ;;
        -s | --status)
            do_status=1
            shift
            ;;
        -u | --unlink)
            do_unlink=1
            shift
            ;;
        -n | --dry-run)
            dry_run=1
            shift
            ;;
        -f | --force)
            force=1
            shift
            ;;
        --no-exclude)
            write_ignore=0
            shift
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        -*) die 1 "Unknown option '$1'. Try --help." ;;
        *)
            [ -z "$repo_arg" ] || die 1 "Unexpected argument '$1'."
            repo_arg="$1"
            shift
            ;;
        esac
    done

    local store
    store="$(resolve_store)"

    if [ "$do_list" -eq 1 ]; then
        log_step "zenith projects in $store (newest first)"
        list_projects "$store"
        exit 0
    fi

    # ─── Locate the repo root; every path below is relative to it ───
    local repo
    repo="$(cd "${repo_arg:-.}" 2>/dev/null && pwd)" ||
        die 1 "Not a directory: ${repo_arg:-.}"
    repo="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)" ||
        die 1 "Not inside a git repository: ${repo_arg:-.}"

    if [ "$do_status" -eq 1 ]; then
        log_step "zenith link status for $repo"
        report_status "$repo" "$store"
        exit 0
    fi

    if [ "$do_unlink" -eq 1 ]; then
        log_step "removing zenith links from $repo"
        remove_links "$repo" "$dry_run"
        [ "$dry_run" -eq 1 ] || rm -f "$repo/$MARKER_RELPATH"
        if [ "$dry_run" -eq 1 ]; then
            log_ok "dry run: would remove $CHANGED_COUNT link(s)."
        else
            log_ok "Removed $CHANGED_COUNT link(s)."
        fi
        exit 0
    fi

    # ─── Resolve the project and verify its tooling directory exists ───
    local slug zenith_dir
    slug="$(resolve_project "$store" "$repo" "$requested_project")"
    zenith_dir="$store/projects/$slug/.zenith"
    [ -d "$zenith_dir" ] || die 2 "No .zenith directory at $zenith_dir"

    log_step "linking $repo"
    log_info "store    $store"
    log_info "project  $slug"

    apply_links "$repo" "$zenith_dir" "$dry_run" "$force"

    [ "$write_ignore" -eq 1 ] && write_exclude "$repo" "$dry_run"

    if [ "$dry_run" -eq 1 ]; then
        log_ok "dry run: would change $CHANGED_COUNT link(s); nothing written."
        exit 0
    fi

    # ─── Cache the choice so later runs stay on the same project ───
    printf '%s\n' "$slug" >"$repo/$MARKER_RELPATH"

    if [ "$CHANGED_COUNT" -eq 0 ]; then
        log_ok "Already linked; nothing to change."
    else
        log_ok "Linked $CHANGED_COUNT path(s) to $slug."
    fi
}

main "$@"
