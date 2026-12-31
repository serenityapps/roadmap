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
#
# Release secrets (maintainer, 2026-12-31): put these at the root of this repo folder (all gitignored) and run the
# script; every app repo then gets its two environments and their secrets, and the gates turn on by themselves:
#   upload.jks      the upload keystore (upload.jsk is read too)
#   .env            UPLOAD_KEYSTORE_PASSWORD=...   (optional: UPLOAD_KEY_PASSWORD=..., default the same password;
#                                                   UPLOAD_KEY_ALIAS=..., default upload)
#   play-sa.json    the Play service account's JSON key
# Environments: release-test (main only, no approval: the internal-track upload) gets all five secrets; release (main
# only, you approve: production) gets PLAY_SERVICE_ACCOUNT_JSON alone. Without the files, environments are still
# created and no secret is touched. Code-owner review, once on, is never turned off by a later run.
# Required checks: REQUIRED_CHECKS (app repos, units, app-template), KIT_REQUIRED_CHECKS, WORKFLOWS_REQUIRED_CHECKS,
# comma-separated, one per code-judging job (PLATFORM §3.6). Unset variables are read from scripts/required-checks.env,
# which PLT-3 commits; a variable set in the environment overrides the file. Until that file exists no check is
# required, because a check that never reports would block every PR.
set -euo pipefail

ORG="serenityapps"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CHECKS_FILE="$SCRIPT_DIR/required-checks.env"
DRY_RUN=0
GATES=0

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=1 ;;
    --gates) GATES=1 ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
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
  if [[ -n "$id" && "$code_owner" -eq 0 ]] && gh api "repos/$ORG/$repo/rulesets/$id" \
      --jq '.rules[] | select(.type == "pull_request") | .parameters.require_code_owner_review' 2>/dev/null | grep -qx true; then
    # Gates only go one way: a run without --gates never turns code-owner review off again.
    echo "  keeping code-owner review on $repo"
    body="$(ruleset_json "$checks" 1)"
  fi
  if [[ -n "$id" ]]; then
    printf '+ update ruleset %s on %s\n' "$id" "$repo"
    printf '%s' "$body" | gh api -X PUT "repos/$ORG/$repo/rulesets/$id" --input - >/dev/null
  else
    printf '+ create ruleset on %s\n' "$repo"
    printf '%s' "$body" | gh api -X POST "repos/$ORG/$repo/rulesets" --input - >/dev/null
  fi
}

# Creates or updates one environment with deployments from main only. $1 repo, $2 name, $3 1 = you must approve.
apply_env() {
  local repo="$1" env="$2" approve="$3" reviewers='[]'
  [[ "$approve" -eq 1 ]] && reviewers="[{\"type\":\"User\",\"id\":$MY_ID}]"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '+ environment "%s" on %s (approval: %s; branch: main)\n' "$env" "$repo" "$( [[ "$approve" -eq 1 ]] && echo you || echo none)"
    return
  fi
  printf '+ environment %s on %s\n' "$env" "$repo"
  printf '{"reviewers":%s,"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' "$reviewers" |
    gh api -X PUT "repos/$ORG/$repo/environments/$env" --input - >/dev/null
  if ! gh api "repos/$ORG/$repo/environments/$env/deployment-branch-policies" \
      --jq '.branch_policies[].name' | grep -qx 'main'; then
    gh api -X POST "repos/$ORG/$repo/environments/$env/deployment-branch-policies" \
      -f name=main -f type=branch >/dev/null
  fi
}

# release-test: the internal-track upload, no approval. release: production, you approve (workflows publish-play.yml).
apply_release_envs() {
  apply_env "$1" release-test 0
  apply_env "$1" release 1
}

# Reads upload.jks (or upload.jsk), .env and play-sa.json from the repo root into HAVE_SECRETS and the SECRET_* values.
# .env is parsed, not sourced: only the three keys below count, and nothing in it runs.
HAVE_SECRETS=0
load_release_secrets() {
  local keystore="" line key value
  for f in upload.jks upload.jsk; do
    [[ -f "$ROOT_DIR/$f" ]] && { keystore="$ROOT_DIR/$f"; break; }
  done
  if [[ -z "$keystore" && ! -f "$ROOT_DIR/.env" && ! -f "$ROOT_DIR/play-sa.json" ]]; then
    echo "note: no upload.jks, .env or play-sa.json in $ROOT_DIR; release secrets left as they are"
    return
  fi
  [[ -n "$keystore" ]] || { echo "error: no upload.jks (or upload.jsk) in $ROOT_DIR" >&2; exit 1; }
  [[ -f "$ROOT_DIR/.env" ]] || { echo "error: no .env in $ROOT_DIR (UPLOAD_KEYSTORE_PASSWORD=...)" >&2; exit 1; }
  [[ -f "$ROOT_DIR/play-sa.json" ]] || { echo "error: no play-sa.json in $ROOT_DIR (the Play service account's JSON key)" >&2; exit 1; }
  SECRET_STORE_PASSWORD=""; SECRET_KEY_PASSWORD=""; SECRET_ALIAS="upload"
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ "$line" =~ ^[[:space:]]*(export[[:space:]]+)?(UPLOAD_KEYSTORE_PASSWORD|UPLOAD_KEY_PASSWORD|UPLOAD_KEY_ALIAS)[[:space:]]*=(.*)$ ]] || continue
    key="${BASH_REMATCH[2]}"
    value="${BASH_REMATCH[3]}"
    value="${value#"${value%%[![:space:]]*}"}"; value="${value%"${value##*[![:space:]]}"}"
    if [[ "$value" == \"*\" || "$value" == \'*\' ]]; then value="${value:1:${#value}-2}"; fi
    case "$key" in
      UPLOAD_KEYSTORE_PASSWORD) SECRET_STORE_PASSWORD="$value" ;;
      UPLOAD_KEY_PASSWORD) SECRET_KEY_PASSWORD="$value" ;;
      UPLOAD_KEY_ALIAS) SECRET_ALIAS="$value" ;;
    esac
  done <"$ROOT_DIR/.env"
  [[ -n "$SECRET_STORE_PASSWORD" ]] || { echo "error: .env has no UPLOAD_KEYSTORE_PASSWORD" >&2; exit 1; }
  [[ -n "$SECRET_KEY_PASSWORD" ]] || SECRET_KEY_PASSWORD="$SECRET_STORE_PASSWORD"
  # base64 without -w0 and with the newlines removed, so it works the same on macOS and Linux.
  SECRET_KEYSTORE="$(base64 <"$keystore" | tr -d '\n\r')"
  [[ -n "$SECRET_KEYSTORE" ]] || { echo "error: $keystore is empty or base64 failed" >&2; exit 1; }
  SECRET_SA="$(cat "$ROOT_DIR/play-sa.json")"
  if ! grep -q '"private_key"' <<<"$SECRET_SA" || ! grep -q '"client_email"' <<<"$SECRET_SA"; then
    echo "error: play-sa.json doesn't look like a service account key (no private_key or client_email)" >&2
    exit 1
  fi
  if command -v keytool >/dev/null 2>&1; then
    local out
    if ! out="$(UPLOAD_KEYSTORE_PASSWORD="$SECRET_STORE_PASSWORD" keytool -list -keystore "$keystore" \
        -storepass:env UPLOAD_KEYSTORE_PASSWORD -alias "$SECRET_ALIAS" 2>&1)"; then
      if grep -qiE 'unable to locate a java runtime|no java runtime' <<<"$out"; then
        # macOS ships a keytool stub that only works once a JDK is installed.
        echo "note: keytool needs Java, which isn't installed here; skipping the keystore password check"
      else
        echo "error: keytool couldn't open $keystore with UPLOAD_KEYSTORE_PASSWORD from .env (alias '$SECRET_ALIAS'). keytool said:" >&2
        grep -v '^Picked up' <<<"$out" | sed 's/^/  /' >&2
        echo "Check the password in .env (one line, no spaces around it unless they are part of it) and the alias:" >&2
        echo "  keytool -list -keystore $keystore    (asks for the password and lists the aliases)" >&2
        exit 1
      fi
    fi
  fi
  echo "release secrets: $(basename "$keystore"), .env (alias $SECRET_ALIAS), play-sa.json"
  HAVE_SECRETS=1
}

# Sets one environment secret from stdin (never on the command line). $1 repo, $2 environment, $3 name, $4 value.
set_secret() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '+ secret %s in %s/%s\n' "$3" "$1" "$2"
    return
  fi
  printf '+ secret %s in %s/%s\n' "$3" "$1" "$2"
  printf '%s' "$4" | gh secret set "$3" --env "$2" --repo "$ORG/$1" >/dev/null
}

apply_release_secrets() {
  local repo="$1"
  set_secret "$repo" release-test UPLOAD_KEYSTORE "$SECRET_KEYSTORE"
  set_secret "$repo" release-test UPLOAD_KEYSTORE_PASSWORD "$SECRET_STORE_PASSWORD"
  set_secret "$repo" release-test UPLOAD_KEY_ALIAS "$SECRET_ALIAS"
  set_secret "$repo" release-test UPLOAD_KEY_PASSWORD "$SECRET_KEY_PASSWORD"
  set_secret "$repo" release-test PLAY_SERVICE_ACCOUNT_JSON "$SECRET_SA"
  # Production only promotes what release-test uploaded, so it gets the service account and never the upload key.
  set_secret "$repo" release PLAY_SERVICE_ACCOUNT_JSON "$SECRET_SA"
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
load_release_secrets
if [[ "$HAVE_SECRETS" -eq 1 && "$GATES" -eq 0 ]]; then
  echo "release secrets found: turning the gates on too (code-owner review before any secret, PLATFORM §7.11)"
  GATES=1
fi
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

# 3. Release environments (apps only; kit and workflows publish nothing), after the gates so no secret lands first
apply_release_envs units
for entry in "${APPS[@]}"; do
  apply_release_envs "${entry%%|*}"
done

# 4. Release secrets, when the files are at the repo root
if [[ "$HAVE_SECRETS" -eq 1 ]]; then
  apply_release_secrets units
  for entry in "${APPS[@]}"; do
    apply_release_secrets "${entry%%|*}"
  done
  echo "done. Every app repo has its release-test and release secrets."
else
  echo "done. No release secrets set (see the top of this script)."
fi
