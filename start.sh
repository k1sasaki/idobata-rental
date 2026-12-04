#!/bin/bash
cd ~/projects/idobata_rental
# すでに起動しているか確認
if pgrep -f "rails s -b 0.0.0.0 -p 3111" > /dev/null; then
    echo "idobata_rental is already running."
    exit 0
fi
echo "Starting idobata_rental in background..."
setsid nohup bash -c '
    export PATH="$HOME/.rbenv/bin:$PATH"
    eval "$(rbenv init -)"
    cd ~/projects/idobata_rental
    bundle exec rails s -b 0.0.0.0 -p 3111
' > /dev/null 2>&1 &
