#!/usr/bin/env bash
# Creates the serenityapps repositories and their settings (PLATFORM.md §3.6, §10; critic round CR-07, confirmation).
# Safe to re-run: existing repos are skipped, rulesets are updated in place, environments are idempotent.
#
# Usage (from the roadmap repo, signed in with an org owner account: `gh auth status`):
#   ./scripts/create-repos.sh            create kit + 20 app repos (README only, no template), ruleset on main,
#                                        release environments; run it again after PLT-5 to add the required checks
#   ./scripts/create-repos.sh --dry-run  print what would happen, change nothing
#   ./scripts/create-repos.sh --gates    at store setup, before the first release secret: require code-owner review
#                                        in kit and workflows (PLATFORM §7.11); refuses until both have CODEOWNERS
# Required checks: REQUIRED_CHECKS (app repos, units, app-template), KIT_REQUIRED_CHECKS, WORKFLOWS_REQUIRED_CHECKS,
# comma-separated, one per code-judging job (PLATFORM §3.6). Unset variables are read from scripts/required-checks.env,
# which PLT-3 commits; a variable set in the environment overrides the file. Until that file exists no check is
# required, because a check that never reports would block every PR.
set -euo pipefail

ORG="serenityapps"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECKS_FILE="$SCRIPT_DIR/required-checks.env"
DRY_RUN=0
GATES=0

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=1 ;;
    --gates) GATES=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

# name|description, in build order (PLATFORM §7.12 decides which also go to the App Store)
APPS=(
  "breathe|Box breathing and calm breathing patterns with a gentle animated guide and haptics. Open source, offline, ad free."
  "compass|Compass with true north from the World Magnetic Model and bearing lock. Open source, offline, ad free."
  "level|Bubble level, ruler and protractor with calibration and slope units. Open source, offline, ad free."
  "magnifier|Magnifier with light, freeze and contrast filters. Open source, offline, ad free."
  "qr|QR and barcode scanner and generator with a safe link preview. Open source, offline, ad free."
  "sound-meter|Sound level meter in dB(A) with calibration and session export. Open source, offline, ad free."
  "interval-timer|Interval, HIIT and Tabata timer with spoken cues. Open source, offline, ad free."
  "focus-timer|Focus timer with work and break blocks and honest stats. Open source, offline, ad free."
  "metronome|Drift-free metronome with setlists. Open source, offline, ad free."
  "tuner|Chromatic tuner for guitar, bass, ukulele and more. Open source, offline, ad free."
  "white-noise|White noise and sleep sounds mixer with a sleep timer. Open source, offline, ad free."
  "voice-recorder|Crash-safe voice recorder with bookmarks and trim. Open source, offline, ad free."
  "image-resizer|Image resizer and photo info (EXIF/GPS) remover. Open source, offline, ad free."
  "habits|Habit tracker with flexible schedules, reminders and widgets. Open source, offline, ad free."
  "steps|Step counter with goals, history and CSV export. Open source, offline, ad free."
  "water|Water tracker with reminders that follow your last drink. Open source, offline, ad free."
  "bill-split|Bill splitter with groups, tips and offline sharing. Open source, offline, ad free."
  "pdf-tools|Merge, split, reorder, compress and sign PDFs on the device. Open source, offline, ad free."
  "meds|Medication reminder built not to miss, with a doctor report. Open source, offline, ad free."
  "doc-scanner|Document scanner to PDF with edge detection, on the device. Open source, offline, ad free."
)
KIT_DESCRIPTION="Shared Flutter packages for serenityapps: design system, app core and device capabilities, one version for every app"

run() {
  # Prints the command; runs it unless --dry-run.
  printf '+ %s\n' "$*"
  if [[ "$DRY_RUN" -eq 0 ]]; then "$@"; fi
}

repo_exists() {
  gh repo view "$ORG/$1" --json name >/dev/null 2>&1
}

# Builds the ruleset JSON for one repo. $1 = comma-separated required checks (may be empty), $2 = 1 for code-owner review.
ruleset_json() {
  local checks="$1" code_owner="$2" contexts="" c
  # bash 3.2 (macOS /bin/bash) treats "${list[@]}" of an empty array as unbound under set -u (CR-20).
  if [[ -n "$checks" ]]; then
    local list=()
    IFS=',' read -r -a list <<<"$checks"
    for c in "${list[@]}"; do
      c="$(printf '%s' "$c" | sed 's/^ *//; s/ *$//')"
      [[ -z "$c" ]] && continue
      contexts+="${contexts:+,}{\"context\":\"${c//\"/\\\"}\"}"
    done
  fi
  local owner_flag=false
  [[ "$code_owner" -eq 1 ]] && owner_flag=true
  local status_rule=""
  if [[ -n "$contexts" ]]; then
    status_rule=",{\"type\":\"required_status_checks\",\"parameters\":{\"strict_required_status_checks_policy\":false,\"required_status_checks\":[${contexts}]}}"
  fi
  cat <<JSON
{
  "name": "main",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": ${owner_flag},
      "require_last_push_approval": false,
      "required_review_thread_resolution": false}}${status_rule}
  ]
}
JSON
}

# Creates or updates the "main" ruleset. $1 repo, $2 checks, $3 code-owner flag.
apply_ruleset() {
  local repo="$1" checks="$2" code_owner="$3" id body
  body="$(ruleset_json "$checks" "$code_owner")"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '+ ruleset "main" on %s (checks: %s; code-owner review: %s)\n' "$repo" "${checks:-none}" "$code_owner"
    return
  fi
  id="$(gh api "repos/$ORG/$repo/rulesets" --jq '.[] | select(.name == "main" and .source_type == "Repository") | .id' 2>/dev/null || true)"
  if [[ -n "$id" ]]; then
    printf '+ update ruleset %s on %s\n' "$id" "$repo"
    printf '%s' "$body" | gh api -X PUT "repos/$ORG/$repo/rulesets/$id" --input - >/dev/null
  else
    printf '+ create ruleset on %s\n' "$repo"
    printf '%s' "$body" | gh api -X POST "repos/$ORG/$repo/rulesets" --input - >/dev/null
  fi
}

# Creates the "release" environment: you as required reviewer, deployments from main only. Secrets come later.
apply_release_env() {
  local repo="$1"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '+ environment "release" on %s (reviewer: you; branch: main)\n' "$repo"
    return
  fi
  printf '+ environment release on %s\n' "$repo"
  printf '{"reviewers":[{"type":"User","id":%s}],"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' "$MY_ID" |
    gh api -X PUT "repos/$ORG/$repo/environments/release" --input - >/dev/null
  if ! gh api "repos/$ORG/$repo/environments/release/deployment-branch-policies" \
      --jq '.branch_policies[].name' | grep -qx 'main'; then
    gh api -X POST "repos/$ORG/$repo/environments/release/deployment-branch-policies" \
      -f name=main -f type=branch >/dev/null
  fi
}

# Reads the three check lists from required-checks.env for any variable not already set (ARC-76). The file is parsed,
# not sourced: only these three KEY=value lines count, and nothing in it runs.
load_required_checks() {
  local key value line
  [[ -f "$CHECKS_FILE" ]] || { echo "note: $CHECKS_FILE not found (PLT-3 writes it); no required checks"; return; }
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" =~ ^(REQUIRED_CHECKS|KIT_REQUIRED_CHECKS|WORKFLOWS_REQUIRED_CHECKS)=(.*)$ ]] || continue
    key="${BASH_REMATCH[1]}"
    value="${BASH_REMATCH[2]}"
    value="${value#\"}"; value="${value%\"}"; value="${value#\'}"; value="${value%\'}"
    if [[ -z "${!key+x}" ]]; then
      printf -v "$key" '%s' "$value"
    fi
  done <"$CHECKS_FILE"
}

# --gates enforces nothing without CODEOWNERS files, so it refuses until PLT-16e has written both (SEC-35).
check_codeowners() {
  local repo missing=0
  for repo in kit workflows; do
    if ! gh api "repos/$ORG/$repo/contents/.github/CODEOWNERS" --jq .path >/dev/null 2>&1; then
      echo "error: $ORG/$repo has no .github/CODEOWNERS (PLT-16e writes it); --gates would enforce nothing" >&2
      missing=1
    fi
  done
  [[ "$missing" -eq 0 ]] || exit 1
}

gh auth status >/dev/null
MY_ID="$(gh api user --jq .id)"
load_required_checks
[[ "$GATES" -eq 1 ]] && check_codeowners

# 1. Repositories
if repo_exists kit; then
  echo "skip: $ORG/kit exists"
else
  # --add-readme gives the repo a main branch, so the ruleset's pull-request rule doesn't block its first commit.
  run gh repo create "$ORG/kit" --public --add-readme --description "$KIT_DESCRIPTION"
fi

for entry in "${APPS[@]}"; do
  name="${entry%%|*}"
  description="${entry#*|}"
  if repo_exists "$name"; then
    echo "skip: $ORG/$name exists"
  else
    # README only, no --template: a template copy would bring app-template's dependabot.yml into idle repos (ARC-77).
    # The app's first PR (`serenity_tool new-app`, PLT-14c) copies the template content in.
    run gh repo create "$ORG/$name" --public --add-readme --description "$description"
  fi
done

# 2. Rulesets (no code-owner review until store setup, PLATFORM §7.11; every code-judging job required, §3.6)
APP_CHECKS="${REQUIRED_CHECKS:-}"
apply_ruleset kit "${KIT_REQUIRED_CHECKS:-}" "$GATES"
apply_ruleset workflows "${WORKFLOWS_REQUIRED_CHECKS:-}" "$GATES"
apply_ruleset app-template "$APP_CHECKS" 0
apply_ruleset units "$APP_CHECKS" 0
for entry in "${APPS[@]}"; do
  apply_ruleset "${entry%%|*}" "$APP_CHECKS" 0
done

# 3. Release environments (apps only; kit and workflows publish nothing)
apply_release_env units
for entry in "${APPS[@]}"; do
  apply_release_env "${entry%%|*}"
done

echo "done. Store secrets are added per app at store setup (MAINTAINER.md §5 and §6)."
