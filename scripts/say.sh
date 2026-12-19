#!/usr/bin/env bash
# ElevenLabs TTS: say.sh <voice_id> <text | @file.txt> <out.mp3> [model_id]
# Env overrides: STABILITY (0.5), SIMILARITY (0.75), STYLE (0), SPEED (1.0)
set -euo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
KEY="${ELEVENLABS_API_KEY:-$(sed -n 's/^ELEVENLABS_API_KEY=//p' "$DIR/.env")}"
[ -n "$KEY" ] || { echo "no key: put ELEVENLABS_API_KEY=... into $DIR/.env" >&2; exit 1; }
[ $# -ge 3 ] || { echo "usage: say.sh <voice_id> <text|@file> <out.mp3> [model_id]" >&2; exit 2; }

VOICE="$1"; TEXT="$2"; OUT="$3"; MODEL="${4:-eleven_multilingual_v2}"
[ "${TEXT:0:1}" = "@" ] && TEXT="$(cat "${TEXT:1}")"

BODY=$(python3 -c 'import json,sys,os; print(json.dumps({"text": sys.argv[1], "model_id": sys.argv[2],
  "voice_settings": {"stability": float(os.environ.get("STABILITY", 0.5)), "similarity_boost": float(os.environ.get("SIMILARITY", 0.75)),
  "style": float(os.environ.get("STYLE", 0)), "speed": float(os.environ.get("SPEED", 1.0)), "use_speaker_boost": True}}))' "$TEXT" "$MODEL")

CODE=$(curl -s -o "$OUT" -w "%{http_code}" -X POST \
  "https://api.elevenlabs.io/v1/text-to-speech/$VOICE?output_format=mp3_44100_128" \
  -H "xi-api-key: $KEY" -H "Content-Type: application/json" -d "$BODY")
if [ "$CODE" != "200" ]; then cat "$OUT" >&2; echo >&2; rm -f "$OUT"; echo "HTTP $CODE" >&2; exit 1; fi
echo "$OUT"
