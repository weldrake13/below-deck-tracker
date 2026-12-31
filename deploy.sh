#!/bin/bash
# Puts the newest main on this server, or the commit given. Run with sudo, because Docker needs it:
#
#   sudo ./deploy.sh [COMMIT]
#
# The site itself runs as the bdtracker account (see README.md).

# Exit immediately if a command exits with a non-zero status
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

main() {
  APP_UID="$(id -u bdtracker)" || { echo "There is no bdtracker account. See README.md." >&2; exit 1; }
  APP_GID="$(id -g bdtracker)"
  export APP_UID APP_GID

  echo "==> Fetching from Git..."
  git fetch origin main
  git checkout -q --detach "${1:-origin/main}"
  git log -1 --format='    %h %s'

  local old new
  old="$(docker image inspect -f '{{.Id}}' below-deck-tracker 2> /dev/null || true)"
  echo "==> Rebuilding and restarting the container..."
  docker compose up -d --build
  new="$(docker image inspect -f '{{.Id}}' below-deck-tracker)"

  # Only the image this replaced. Never prune: that reaches the other apps' images.
  if [ -n "$old" ] && [ "$old" != "$new" ]; then
    docker image rm "$old" > /dev/null || true
  fi
  echo "==> Deployment complete!"
}

# In a function, and exit straight after: the checkout may replace this file while bash reads it.
main "$@"
exit
