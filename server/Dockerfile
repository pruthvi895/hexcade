# Mafia Table room server for Render's free web service (or any Docker host).
# Build context = root of the Pages repo (pruthvi895/mafia-table-online), so the
# published client pack (index.pck) is baked in. At start the container also
# fetches the newest index.pck from GitHub Pages (PCK_URL), so the server always
# matches the client people are playing, without a rebuild.
#   docker build -f server/Dockerfile -t mafia-server .
#   docker run -p 10000:10000 -e PORT=10000 mafia-server
# nginx listens on $PORT: GET /healthz -> 200 "ok", WebSocket upgrades -> Godot.
FROM debian:bookworm-slim
ARG GODOT_VERSION=4.7.2
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip nginx libfontconfig1 \
 && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL -o /tmp/g.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
 && unzip -q /tmp/g.zip -d /opt && mv /opt/Godot_v${GODOT_VERSION}-stable_linux.x86_64 /opt/godot && chmod +x /opt/godot && rm /tmp/g.zip
COPY index.pck /app/game.pck
COPY server/nginx.conf /app/nginx.conf.in
COPY server/start.sh /app/start.sh
ENV PORT=10000 \
    GAME_PORT=9080 \
    BOT_DELAY=0.9 \
    AFK=60 \
    PCK_URL=https://pruthvi895.github.io/mafia-table-online/index.pck
EXPOSE 10000
CMD ["bash", "/app/start.sh"]
