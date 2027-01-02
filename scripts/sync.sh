#!/usr/bin/env bash
# Copies the data BeOUT+ TV reads from the original project (tshi-dev/UrTV, tshi-dev/urtv-data) into this repository.
# Only data: pictures, fonts, pages, catalogues, games, market prices, flags. No code.
# Usage: scripts/sync.sh <push-url-of-this-repo>
set -euo pipefail
DEST="$1"
WORK="$(mktemp -d)"
RAW_OLD="https://raw.githubusercontent.com/tshi-dev/UrTV/master/"
RAW_NEW="https://raw.githubusercontent.com/BeOUT-Plus/beout-tv-data/master/"
REL_OLD="https://github.com/tshi-dev/UrTV/releases/download/"
REL_NEW="https://github.com/BeOUT-Plus/beout-releases/releases/download/"
changed=0

# sync <source repo> <source branch> <branch here> <paths ('.' = everything)>
sync() {
  local repo="$1" from="$2" to="$3"; shift 3
  local up="$WORK/up-$to" dst="$WORK/dst-$to"
  git clone -q --depth 1 -b "$from" "https://github.com/$repo" "$up"
  if git ls-remote --exit-code --heads "$DEST" "$to" >/dev/null; then
    git clone -q --depth 1 -b "$to" "$DEST" "$dst"
  else
    git init -q "$dst"; git -C "$dst" checkout -q --orphan "$to"; git -C "$dst" remote add origin "$DEST"
  fi
  for p in "$@"; do
    if [ "$p" = "." ]; then
      rsync -a --delete --exclude .git --exclude .github "$up"/ "$dst"/
    else
      mkdir -p "$dst/$p"; rsync -a --delete "$up/$p"/ "$dst/$p"/
    fi
  done
  # addresses inside the data point here, not to the original project
  { grep -rlF -e "$RAW_OLD" -e "$REL_OLD" "$dst" --include='*.json' --exclude-dir=.git 2>/dev/null || true; } | while read -r f; do
    sed -i "s#${RAW_OLD}#${RAW_NEW}#g; s#${REL_OLD}#${REL_NEW}#g" "$f"
  done
  # BeOUT+ TV does not offer the original project's diagnostic app: its flag is always off here, whatever upstream says
  find "$dst" -name doctor.json -not -path '*/.git/*' | while read -r f; do printf '{\n "v": 1,\n "on": false\n}\n' > "$f"; done
  # nor the original author's messages to his own users, nor his switch for the games: BeOUT+ TV has every game built in and open
  find "$dst" -name announcements.json -path '*/notices/*' -not -path '*/.git/*' | while read -r f; do printf '{\n "v": 1,\n "notices": []\n}\n' > "$f"; done
  find "$dst" -name games.json -path '*/release/*' -not -path '*/.git/*' | while read -r f; do printf '{\n "v": 1,\n "games": {}\n}\n' > "$f"; done
  git -C "$dst" add -A
  if ! git -C "$dst" diff --cached --quiet; then
    git -C "$dst" -c user.name="BeOUT+ sync" -c user.email="sync@beout.plus" commit -q -m "Sync from $repo@$from ($(git -C "$up" rev-parse --short HEAD))"
    git -C "$dst" push -q origin "HEAD:refs/heads/$to"
    echo "updated $to"; changed=1
  else
    echo "unchanged $to"
  fi
}

sync tshi-dev/UrTV       master         master         assets photos   # dist/ is BeOUT+ TV's own page (built in the private repo), never upstream's
sync tshi-dev/UrTV       data-catalogue data-catalogue .
sync tshi-dev/UrTV       data-games     data-games     .
sync tshi-dev/UrTV       data-markets   data-markets   .
sync tshi-dev/UrTV       data-leagues   data-leagues   .
sync tshi-dev/UrTV       data-screens   data-screens   .
sync tshi-dev/urtv-data  data           urtv-data      .
rm -rf "$WORK"
