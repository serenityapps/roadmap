#!/usr/bin/env bash
# Creates the serenityapps repositories and their settings (PLATFORM.md §3.6, §10; critic round CR-07).
# Safe to re-run: existing repos are skipped, rulesets are updated in place, environments are idempotent.
#
# Usage (from the roadmap repo, signed in with an org owner account: `gh auth status`):
#   ./scripts/create-repos.sh                 create kit + 19 app repos, ruleset on main, release environments
#   ./scripts/create-repos.sh --dry-run       print what would happen, change nothing
#   ./scripts/create-repos.sh --gates         after the first store release only: require code-owner review in
#                                             kit and workflows (PLATFORM §7.11)
#   REQUIRED_CHECKS="ci / ci" ./scripts/create-repos.sh
#                                             also require these CI checks (comma-separated) in app repos, units and
#                                             app-template; KIT_REQUIRED_CHECKS and WORKFLOWS_REQUIRED_CHECKS do the
#                                             same for kit and workflows. Use the names PLT-3 writes in MAINTAINER.md;
#                                             a check that never reports would block every PR, so leave them unset
#                                             until then.
set -euo pipefail

ORG="serenityapps"
TEMPLATE="$ORG/app-template"
DRY_RUN=0
GATES=0

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=1 ;;
    --gates) GATES=1 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

# name|description, in build order (PLATFORM §7.12 decides which also go to the App Store)
APPS=(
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
  IFS=',' read -r -a list <<<"$checks"
  for c in "${list[@]}"; do
    c="$(printf '%s' "$c" | sed 's/^ *//; s/ *$//')"
    [[ -z "$c" ]] && continue
    contexts+="${contexts:+,}{\"context\":\"${c//\"/\\\"}\"}"
  done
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

gh auth status >/dev/null
MY_ID="$(gh api user --jq .id)"

# 1. Repositories
if repo_exists kit; then
  echo "skip: $ORG/kit exists"
else
  # --add-readme gives kit a main branch, so the ruleset's pull-request rule doesn't block its first commit.
  run gh repo create "$ORG/kit" --public --add-readme --description "$KIT_DESCRIPTION"
fi

for entry in "${APPS[@]}"; do
  name="${entry%%|*}"
  description="${entry#*|}"
  if repo_exists "$name"; then
    echo "skip: $ORG/$name exists"
  else
    run gh repo create "$ORG/$name" --public --template "$TEMPLATE" --description "$description"
  fi
done

# 2. Rulesets (no code-owner review until the first store release, PLATFORM §7.11)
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
