#!/usr/bin/env bash
# Voices on a bad line (LB-6): a room's night with three phones of one team, 75 ms ± 30 each way and 3 of 100 packets lost.
# One speaks, one reports her, one hears her to the end; off means off; then the sound that was reported is opened.
# The brain is the real server code with a pretend store. About a minute.
# Usage: kv_voice_net.sh [seconds] ; LINE="75 30 0.03" (delay, jitter, loss)
set -euo pipefail
cd "$(dirname "$0")/../.." || exit 1
PLAY="${1:-45}"
PORT=7793; WAY=7794
D="${KEEP:-$(mktemp -d)}"
export GAME_SERVER_TOKEN="ci-voice-$RANDOM" NAKAMA_HTTP_KEY="ci-key-$RANDOM" SERVER_ID="gs-voice" GAME_SERVER_PUBLIC_HOST=127.0.0.1 NAKAMA_URL="http://127.0.0.1:7797"
if [[ ! -f server/build/index.js || -n "$(find server/src -newer server/build/index.js -print -quit)" ]]; then
  (cd server && { [[ -d node_modules ]] || npm ci --no-audit --no-fund; } && npm run build) >&2
fi
MODE=kv_survive TEAM_SIZE=4 RULES='{"bots":"fill"}' LEVEL=1 node server/test/room_brain.js 7797 "$D/room.json" > "$D/brain" 2>&1 & BRAIN=$!
godot --headless --path . -- --server --port "$PORT" > "$D/server" 2>&1 & SERVER=$!
# shellcheck disable=SC2086
node tools/ci/kv_bad_line.js "$WAY" "$PORT" ${LINE:-75 30 0.03} > "$D/line" 2>&1 & BAD_LINE=$!
trap 'kill $SERVER $BRAIN $BAD_LINE 2>/dev/null || true' EXIT
for _ in $(seq 1 360); do grep -q "ROOM waits" "$D/server" && break; sleep 0.5; done
CERT="$(sed -n 's/^SERVER CERT //p' "$D/server")"
PIDS=(); I=0; BAD=0
for n in Asha Bina Chand; do
  XDG_DATA_HOME="$D/home_$n" godot --headless --path . res://tests/integration/kv_voice_client.tscn -- --port "$WAY" --token "$(node -p "require('$D/room.json').token")" \
    --ticket "$(node -p "require('$D/room.json').tickets[$I]")" --cert-b64 "$CERT" --seconds "$PLAY" --name "$n" > "$D/$n" 2>&1 &
  PIDS+=($!); I=$((I + 1))
done
for p in "${PIDS[@]}"; do wait "$p" || BAD=1; done
grep -hs "KV VOICE" "$D"/Asha "$D"/Bina "$D"/Chand || true
curl -fsS -X POST -d '{}' "$NAKAMA_URL/v2/rpc/test_voices?http_key=$NAKAMA_HTTP_KEY" > "$D/voices.json"
node -e '
  const v = require(process.argv[1]), { decode, wav } = require("./server/tools/voice_listen.js");
  const r = decode(v.parts), s = r.samples;
  let turns = 0; for (let i = 1; i < s.length; i++) if (s[i - 1] < 0 && s[i] >= 0) turns++;
  require("fs").writeFileSync(process.argv[2], wav(s));
  const hz = turns / (r.pieces * 0.04), ok = v.reports.length === 1 && v.mutes.length === 1 && v.mutes[0][1][0] === v.reports[0].target && r.seconds > 9 && r.seconds < 16 && hz > 340 && hz < 420;
  console.log("KV VOICE evidence " + (ok ? "PASS" : "FAIL") + ": " + v.reports.length + " report, " + r.seconds.toFixed(1) + " s, " + r.pieces + " pieces, a tone of " + hz.toFixed(0) + " Hz (382 was said)");
  process.exit(ok ? 0 : 1);' "$D/voices.json" "$D/heard.wav" || BAD=1
sed -i '/^ERROR: TLS handshake error: -30464/,/^mbedtls error: returned -0x7700/d' "$D/server"      # as in kv_crowd.sh: the last packets of a phone that is gone
for log in server Asha Bina Chand; do
  tools/ci/check_log.sh "$D/$log" > /dev/null || { echo "::error::errors in $log"; tools/ci/check_log.sh "$D/$log" | head -10; BAD=1; }
done
exit "$BAD"
