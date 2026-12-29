# Rebuilds the head's picture and the whole model, then draws it.  sh look.sh <folder> "views"
set -e; cd "$(dirname "$0")"; [ -n "$SKIN" ] && python3 skin.py $1 $1/laid.jpg 2>&1 | tail -1; python3 build.py $1 look | tail -7; node view.mjs $1/all.json $1/b.png "$2" 480 2>&1 | grep -v GL_ || true
