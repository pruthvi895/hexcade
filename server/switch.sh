#!/usr/bin/env bash
# Used by the "Server ON" / "Server OFF" workflows.
#   switch.sh cloud on|off   resume/suspend the Render service (RENDER_API_KEY, RENDER_SERVICE_ID)
#   switch.sh laptop on|off  write server_flag.json (the laptop watcher reads it every 2 min);
#                            off also clears the laptop URL in server_config.js so clients go straight to the cloud.
#   switch.sh status         print both states to the job summary
set -euo pipefail
what="$1"; state="${2:-}"
SUM="${GITHUB_STEP_SUMMARY:-/dev/stdout}"
api() { curl -sS -o /tmp/render.json -w '%{http_code}' -X "$1" "https://api.render.com/v1/services/${RENDER_SERVICE_ID}$2" \
  -H "Authorization: Bearer ${RENDER_API_KEY}" -H "Accept: application/json"; }
case "$what" in
  cloud)
    if [ -z "${RENDER_API_KEY:-}" ] || [ -z "${RENDER_SERVICE_ID:-}" ]; then
      echo "::error::Set secret RENDER_API_KEY and variable RENDER_SERVICE_ID first"; exit 1; fi
    verb=$([ "$state" = on ] && echo resume || echo suspend)
    code=$(api POST "/$verb")
    echo "Render $verb -> HTTP $code $(cat /tmp/render.json 2>/dev/null)"
    # 202 = done; 400/409 usually means it was already in that state.
    case "$code" in 2*) ;; 400|409) echo "::warning::Render said $code (already $state?)";; *) exit 1;; esac
    if [ "$state" = on ]; then
      url=$(api GET "" >/dev/null; python3 -c "import json;print(json.load(open('/tmp/render.json')).get('serviceDetails',{}).get('url',''))" 2>/dev/null || true)
      # Start the cold start now so the first player waits less.
      [ -n "$url" ] && for i in 1 2 3 4 5 6; do curl -s -o /dev/null --max-time 20 "$url/healthz" && break; sleep 10; done
    fi
    echo "- Cloud server: **$state**" >> "$SUM" ;;
  laptop)
    printf '{"laptop": "%s"}\n' "$state" > server_flag.json
    files="server_flag.json"
    if [ "$state" = off ]; then echo "window.MAFIA_SERVER = '';" > server_config.js; files="$files server_config.js"; fi
    git config user.name "Pruthvi Raju"; git config user.email "pruthvi895@users.noreply.github.com"
    git add $files
    if git diff --cached --quiet; then echo "laptop already $state"; else
      git commit -m "[grok] laptop server $state"
      for i in 1 2 3 4 5; do git pull --rebase -q origin "${GITHUB_REF_NAME:-main}" && git push -q origin "HEAD:${GITHUB_REF_NAME:-main}" && break; sleep 3; done
    fi
    echo "- Laptop server: **$state** (the laptop picks this up within 2 minutes when it is on)" >> "$SUM" ;;
  status)
    if [ -n "${RENDER_API_KEY:-}" ] && [ -n "${RENDER_SERVICE_ID:-}" ]; then
      api GET "" >/dev/null
      python3 - "$SUM" <<'PY'
import json,sys
d=json.load(open('/tmp/render.json'))
open(sys.argv[1],'a').write("- Cloud: %s (%s)\n" % ("off (suspended)" if d.get('suspended')=='suspended' else 'on', d.get('serviceDetails',{}).get('url','')))
PY
    fi
    echo "- Laptop flag: $(cat server_flag.json)" >> "$SUM"
    echo "- Laptop URL: $(cat server_config.js)" >> "$SUM" ;;
esac
