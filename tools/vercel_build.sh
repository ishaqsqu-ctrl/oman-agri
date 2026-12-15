#!/usr/bin/env bash
# Builds the web app on Vercel (vercel.json). Keys come from the Vercel
# project's environment variables, never from the repository:
#   SUPABASE_URL, SUPABASE_ANON_KEY  (public client values)
#   MAPTILER_KEY                     (optional; domain-restricted client key)
set -euo pipefail
FLUTTER_VERSION=3.47.9
if [ ! -x "$HOME/flutter/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$HOME/flutter"
fi
export PATH="$HOME/flutter/bin:$PATH"
flutter config --no-analytics >/dev/null
cd app
flutter pub get
flutter build web --release --no-web-resources-cdn \
  --dart-define=SUPABASE_URL="${SUPABASE_URL:-}" \
  --dart-define=SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-}" \
  --dart-define=MAPTILER_KEY="${MAPTILER_KEY:-}"
