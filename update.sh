#!/usr/bin/env bash
# dtrace-ai-tools-customize distribution updater
# Pulls latest content from upstream repos and refreshes references/
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REFS_DIR="$SCRIPT_DIR/references"
MANIFEST="$SCRIPT_DIR/.dist-manifest.json"

DTCTL_REPO="git@github.com:dynatrace-oss/dtctl.git"
DFA_REPO="git@github.com:Dynatrace/dynatrace-for-ai.git"

DFA_SKILLS=(
  dt-dql-essentials
  dt-obs-logs
  dt-obs-services
  dt-obs-kubernetes
  dt-obs-hosts
  dt-obs-problems
  dt-obs-tracing
  dt-alerting
  dt-app-dashboards
  dt-app-notebooks
  dt-obs-frontends
  dt-obs-predictive-analytics
  dt-obs-aws
  dt-obs-azure
  dt-obs-gcp
  dt-js-runtime
  dt-migration
)

info()  { echo "  [info]  $*"; }
step()  { echo ""; echo "▶ $*"; }
ok()    { echo "  [ok]    $*"; }
warn()  { echo "  [warn]  $*"; }

TMPDIR_BASE=$(mktemp -d)
trap 'rm -rf "$TMPDIR_BASE"' EXIT

step "Cloning dynatrace-oss/dtctl (shallow)"
DTCTL_TMP="$TMPDIR_BASE/dtctl"
git clone --depth=1 --quiet "$DTCTL_REPO" "$DTCTL_TMP"
DTCTL_SHA=$(git -C "$DTCTL_TMP" rev-parse HEAD)
ok "dtctl @ $DTCTL_SHA"

step "Cloning Dynatrace/dynatrace-for-ai (shallow)"
DFA_TMP="$TMPDIR_BASE/dfa"
git clone --depth=1 --quiet "$DFA_REPO" "$DFA_TMP"
DFA_SHA=$(git -C "$DFA_TMP" rev-parse HEAD)
ok "dynatrace-for-ai @ $DFA_SHA"

step "Syncing dtctl skill references → references/dtctl/"
DTCTL_DEST="$REFS_DIR/dtctl"
rm -rf "$DTCTL_DEST"
mkdir -p "$DTCTL_DEST"

DTCTL_SKILL_SRC="$DTCTL_TMP/skills/dtctl"
cp "$DTCTL_SKILL_SRC/SKILL.md" "$DTCTL_DEST/SKILL.md"
mkdir -p "$DTCTL_DEST/references"
cp -r "$DTCTL_SKILL_SRC/references/." "$DTCTL_DEST/references/"
ok "Copied SKILL.md + $(find "$DTCTL_DEST/references" -type f | wc -l | tr -d ' ') reference files"

step "Syncing dynatrace-for-ai skills → references/dfa/"
DFA_DEST="$REFS_DIR/dfa"
rm -rf "$DFA_DEST"
mkdir -p "$DFA_DEST"

for skill in "${DFA_SKILLS[@]}"; do
  SRC="$DFA_TMP/skills/$skill"
  DEST="$DFA_DEST/$skill"

  if [[ ! -d "$SRC" ]]; then
    warn "skill not found in upstream: $skill — skipping"
    continue
  fi

  mkdir -p "$DEST"
  [[ -f "$SRC/SKILL.md" ]] && cp "$SRC/SKILL.md" "$DEST/SKILL.md"
  if [[ -d "$SRC/references" ]]; then
    mkdir -p "$DEST/references"
    cp -r "$SRC/references/." "$DEST/references/"
  fi
  info "$skill synced ($(find "$DEST" -type f | wc -l | tr -d ' ') files)"
done

ok "All DFA skills synced"

step "Writing .dist-manifest.json"
NOW=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
cat > "$MANIFEST" <<EOF
{
  "updated_at": "$NOW",
  "sources": {
    "dtctl": {
      "repo": "$DTCTL_REPO",
      "commit": "$DTCTL_SHA"
    },
    "dynatrace-for-ai": {
      "repo": "$DFA_REPO",
      "commit": "$DFA_SHA"
    }
  },
  "skills_included": $(printf '%s\n' "${DFA_SKILLS[@]}" | jq -R . | jq -sc .)
}
EOF
ok "Manifest written"

echo ""
echo "✓ Distribution updated at $NOW"
echo "  dtctl:            $DTCTL_SHA"
echo "  dynatrace-for-ai: $DFA_SHA"
echo ""
echo "  references/dtctl/   — dtctl command skill + DQL/config/troubleshooting refs"
echo "  references/dfa/     — ${#DFA_SKILLS[@]} DFA skills"
