#!/bin/bash

APP_NAME="idobata_rental"
PORT=3111

PID=$(lsof -t -i :$PORT)

if [ -z "$PID" ]; then
  echo "=== $APP_NAME is not running ==="
  exit 0
fi

echo "=== Stopping $APP_NAME (PID: $PID) ==="
kill "$PID"

sleep 1
if ps -p "$PID" > /dev/null; then
  kill -9 "$PID"
fi

echo "=== $APP_NAME stopped ==="
