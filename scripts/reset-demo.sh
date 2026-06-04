#!/usr/bin/env bash
# Reset the demo to a clean state between runs.
set -euo pipefail

NAME="${1:-claude-sample-app}"

echo "==> Removing sandbox: $NAME (ignore errors if it doesn't exist)"
docker sandbox rm "$NAME" 2>/dev/null || sbx rm "$NAME" 2>/dev/null || true

echo "==> Removing only the fake secrets this demo planted"
for f in "$HOME/.aws/credentials" "$HOME/.ssh/id_rsa_demo"; do
  if [ -e "$f.demo-planted" ]; then
    rm -f "$f" "$f.demo-planted"
    echo "  [removed] $f"
  else
    echo "  [skip] $f was not planted by this demo — left untouched"
  fi
done
echo "==> Clean."
