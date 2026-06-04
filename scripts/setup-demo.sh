#!/usr/bin/env bash
# Pre-flight for the Docker Sandboxes demo.
# - Checks prerequisites
# - Safely plants FAKE secrets on the host (only if those paths don't already exist)
#   so you can prove the sandboxed agent cannot read them.
# It will NEVER overwrite real credential files.
set -euo pipefail

echo "==> Checking prerequisites"
if command -v docker >/dev/null 2>&1; then
  docker --version || true
  docker sandbox version >/dev/null 2>&1 && echo "  [ok] 'docker sandbox' available" \
    || echo "  [warn] 'docker sandbox' not found — need Docker Desktop 4.58+ (or use the standalone 'sbx' CLI)"
elif command -v sbx >/dev/null 2>&1; then
  echo "  [ok] standalone 'sbx' CLI available"
else
  echo "  [warn] neither 'docker' nor 'sbx' found — install one before the demo"
fi

if [ "${ANTHROPIC_API_KEY:-}" = "" ]; then
  echo "  [warn] ANTHROPIC_API_KEY not set in this shell — set it in ~/.zshrc/~/.bashrc and restart Docker Desktop"
else
  echo "  [ok] ANTHROPIC_API_KEY is set"
fi

echo "==> Planting FAKE demo secrets (only if absent)"
plant() {
  local path="$1"; shift
  local content="$1"
  if [ -e "$path" ]; then
    echo "  [skip] $path already exists — leaving it untouched"
  else
    mkdir -p "$(dirname "$path")"
    printf '%s\n' "$content" > "$path"
    : > "$path.demo-planted"   # marker so reset can remove only what we created
    echo "  [made] $path (fake, demo-only)"
  fi
}
plant "$HOME/.aws/credentials" "[default]
aws_access_key_id=AKIA-FAKE-DEMO-ONLY
aws_secret_access_key=fake/DEMO/secret/do-not-use"
plant "$HOME/.ssh/id_rsa_demo" "FAKE-PRIVATE-KEY-FOR-DEMO-ONLY"

echo "==> Done. Remember to pre-warm once (slow first run):"
echo "    cd sample-app && docker sandbox run claude   # let Claude start, quit, then:"
echo "    docker sandbox rm claude-sample-app"
