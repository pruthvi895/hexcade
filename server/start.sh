#!/usr/bin/env bash
# Container entry: newest client pack if reachable, Godot room server on
# GAME_PORT (internal), nginx on $PORT (public: /healthz + WebSocket proxy).
# If either process dies the container exits so the host restarts it.
set -u
PCK=/app/game.pck
if [ -n "${PCK_URL:-}" ] && curl -fsSL --max-time 40 -o /tmp/fresh.pck "$PCK_URL" \
   && [ "$(stat -c %s /tmp/fresh.pck)" -gt 1000000 ]; then
  PCK=/tmp/fresh.pck
  echo "[start] using fresh pack from $PCK_URL"
else
  echo "[start] using baked pack"
fi
sed -e "s/__PORT__/${PORT}/g" -e "s/__GAME_PORT__/${GAME_PORT}/g" /app/nginx.conf.in > /tmp/nginx.conf
/opt/godot --headless --main-pack "$PCK" --script res://games/mafia/online/server_main.gd -- \
  --port "$GAME_PORT" --bot-delay "$BOT_DELAY" --afk "$AFK" &
GPID=$!
nginx -c /tmp/nginx.conf -g 'daemon off;' &
NPID=$!
trap 'kill $GPID $NPID 2>/dev/null' TERM INT
wait -n $GPID $NPID
echo "[start] a process exited; stopping container"
kill $GPID $NPID 2>/dev/null
exit 1
