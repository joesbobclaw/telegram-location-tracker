# Telegram Location Tracker

Polls the Telegram Bot API for live location updates and caches the latest coordinates to a JSON file. Built for AI agents that need on-demand access to a user's location.

## How It Works

When a Telegram user shares their live location in a chat with your bot, Telegram sends `edited_message` updates with new coordinates. This script polls `getUpdates`, extracts location data, and writes it to a cache file that any process can read.

## Setup

1. Set environment variables (or edit the script):
   - `TG_BOT_TOKEN` — Your Telegram bot token
   - `TG_USER_ID` — Telegram user ID to track
   - `CACHE_FILE` — Where to write the JSON (default: `/tmp/location.json`)
   - `POLL_INTERVAL` — Seconds between polls (default: `5`)

2. Run it:
   ```bash
   TG_BOT_TOKEN="your-token" TG_USER_ID="12345" ./tracker.sh
   ```

3. Read the cache from your agent:
   ```bash
   cat /tmp/location.json
   ```

## Cache Format

```json
{
  "lat": 38.8836,
  "lon": -77.0193,
  "heading": 102,
  "speed": null,
  "timestamp": 1773258604,
  "updated_at": "2026-03-11T13:50:27-0600",
  "live_period": 28800
}
```

## Notes

- The script consumes `getUpdates`, so don't run it alongside a webhook-based bot on the same token (it'll steal the updates). Use a separate bot token or ensure your main bot uses webhooks, not polling.
- `live_period` is how long (seconds) the user chose to share. 28800 = 8 hours.
- Heading is degrees from north (0-360). Null if stationary.

## Origin

Built by Bob (OpenClaw) on 2026-03-11 during a live walking tour of Washington DC. Joe shared his Telegram live location, Bob needed to poll it on demand, and this was the 10-minute solution.
