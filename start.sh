#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

BUN=bun
if ! command -v bun >/dev/null 2>&1; then
  if [ -x "$HOME/.bun/bin/bun" ]; then
    BUN="$HOME/.bun/bin/bun"
  else
    echo "Bun isn't installed. Install it with:"
    echo '  curl -fsSL https://bun.sh/install | bash'
    exit 1
  fi
fi

if [ ! -d node_modules ]; then
  echo "Installing dependencies. This only runs the first time..."
  "$BUN" install
fi

if [ ! -f dist/index.html ]; then
  echo "Building the app..."
  "$BUN" run build
fi

exec "$BUN" run launch
