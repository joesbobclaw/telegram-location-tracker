#!/bin/bash
# Telegram Location Tracker
# Polls the Telegram Bot API for live location updates, caches to JSON.
# 
# Environment variables:
#   TG_BOT_TOKEN    — Telegram bot token (required)
#   TG_USER_ID      — User ID to track (required)
#   CACHE_FILE      — Output JSON path (default: /tmp/location.json)
#   POLL_INTERVAL   — Seconds between polls (default: 5)
#   OFFSET_FILE     — Persistent offset file (default: /tmp/tg-location-offset)

set -euo pipefail

: "${TG_BOT_TOKEN:?TG_BOT_TOKEN is required}"
: "${TG_USER_ID:?TG_USER_ID is required}"
CACHE_FILE="${CACHE_FILE:-/tmp/location.json}"
POLL_INTERVAL="${POLL_INTERVAL:-5}"
OFFSET_FILE="${OFFSET_FILE:-/tmp/tg-location-offset}"

OFFSET=""
if [ -f "$OFFSET_FILE" ]; then
    OFFSET=$(cat "$OFFSET_FILE")
fi

echo "$(date) Location tracker started"
echo "  Tracking user: $TG_USER_ID"
echo "  Cache: $CACHE_FILE"
echo "  Polling every ${POLL_INTERVAL}s"

while true; do
    OFFSET_PARAM=""
    if [ -n "$OFFSET" ]; then
        OFFSET_PARAM="&offset=$OFFSET"
    fi

    RESPONSE=$(curl -s --max-time 10 \
        "https://api.telegram.org/bot${TG_BOT_TOKEN}/getUpdates?timeout=${POLL_INTERVAL}&allowed_updates=%5B%22edited_message%22%2C%22message%22%5D${OFFSET_PARAM}" \
        2>/dev/null || echo '{"ok":false}')

    python3 << PYEOF
import json, time, sys

try:
    data = json.loads('''$RESPONSE''')
except:
    sys.exit(0)

if not data.get('ok'):
    sys.exit(0)

max_id = None
for update in data.get('result', []):
    uid = update.get('update_id', 0)
    if max_id is None or uid > max_id:
        max_id = uid

    msg = update.get('edited_message') or update.get('message', {})
    loc = msg.get('location')
    from_user = msg.get('from', {})

    if loc and str(from_user.get('id', '')) == '$TG_USER_ID':
        entry = {
            'lat': loc['latitude'],
            'lon': loc['longitude'],
            'heading': loc.get('heading'),
            'speed': loc.get('speed'),
            'timestamp': msg.get('edit_date', msg.get('date', int(time.time()))),
            'updated_at': time.strftime('%Y-%m-%dT%H:%M:%S%z'),
            'live_period': loc.get('live_period'),
            'user_id': '$TG_USER_ID'
        }
        with open('$CACHE_FILE', 'w') as f:
            json.dump(entry, f, indent=2)
        print(f"Updated: {entry['lat']}, {entry['lon']} @ {entry['updated_at']}")

if max_id is not None:
    with open('$OFFSET_FILE', 'w') as f:
        f.write(str(max_id + 1))
PYEOF

    sleep "$POLL_INTERVAL"
done
