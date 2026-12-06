#!/usr/bin/env bash
# Checks every URL in sites.txt and emails when one goes down or comes back.
# State (the sites that were down last run) lives in $STATE_DIRECTORY, which
# systemd creates. `check.sh test` sends a test email and checks nothing.
set -euo pipefail
cd "$(dirname "$0")"
state=${STATE_DIRECTORY:-state}

# Brevo SMTP, not the HTTP API: API keys only work from allow-listed IPs.
send() { # subject, text
  printf 'From: Uptime monitor <%s>\nTo: %s\nSubject: %s\nDate: %s\nMIME-Version: 1.0\nContent-Type: text/plain; charset=UTF-8\n\n%s\n' \
    "$ALERT_FROM" "$ALERT_TO" "$1" "$(date -u '+%a, %d %b %Y %H:%M:%S +0000')" "$2" |
    awk '{ printf "%s\r\n", $0 }' |
    curl -sS --ssl-reqd --url smtp://smtp-relay.brevo.com:587 \
      -K <(printf 'user = "%s:%s"\n' "$BREVO_SMTP_LOGIN" "$BREVO_SMTP_KEY") \
      --mail-from "$ALERT_FROM" --mail-rcpt "$ALERT_TO" --upload-file -
}

if [ "${1:-}" = test ]; then
  send "TEST: uptime alerts work" \
    "Test from $HOSTNAME at $(date -u '+%Y-%m-%d %H:%M UTC'). DOWN and RECOVERED emails take this same path."
  exit 0
fi

check() {
  # -w prints 000 itself when there is no response; only the exit code is ignored
  curl -sS -L -o /dev/null -w '%{http_code}' --max-time 20 "$1" 2>/dev/null || true
}

mkdir -p "$state"
touch "$state/down.txt"
: > "$state/now-down.txt"

while read -r url; do
  [ -z "$url" ] && continue
  code=$(check "$url")
  if [ "$code" != 200 ]; then
    sleep 20 # one retry so a single slow response doesn't page anyone
    code=$(check "$url")
  fi
  echo "$url $code"
  [ "$code" = 200 ] || echo "$url $code" >> "$state/now-down.txt"
done < sites.txt

went_down=$(grep -vFf <(cut -d' ' -f1 "$state/down.txt") "$state/now-down.txt" || true)
came_back=$(grep -vFf <(cut -d' ' -f1 "$state/now-down.txt") "$state/down.txt" | cut -d' ' -f1 || true)

if [ -n "$went_down" ]; then
  send "DOWN: $(echo "$went_down" | cut -d' ' -f1 | sed 's#https://##' | paste -sd, -)" \
    "These sites failed twice in a row (URL, HTTP status; 000 = no response):

$went_down

Checked from $HOSTNAME at $(date -u '+%Y-%m-%d %H:%M UTC'). You'll get another email when they recover."
fi
if [ -n "$came_back" ]; then
  send "RECOVERED: $(echo "$came_back" | sed 's#https://##' | paste -sd, -)" \
    "These sites answer 200 again:

$came_back

Checked from $HOSTNAME at $(date -u '+%Y-%m-%d %H:%M UTC')."
fi

# Saved only after the emails went out: if a send failed, the next run sees
# the same change and tries again.
mv "$state/now-down.txt" "$state/down.txt"
