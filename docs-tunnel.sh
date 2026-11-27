#!/bin/bash
# Anchor 1 文档站 Cloudflare 隧道常驻包装脚本（由 launchd tech.archon.anchor-docs-tunnel 管理）
# 每次隧道重启后自动把新的公网地址（含访问口令）写入 .docs-tunnel-url
cd "$(dirname "$0")"
LOG=.docs-tunnel.log
URLFILE=.docs-tunnel-url
TOKEN=$(cat .docs-token 2>/dev/null || echo 5121e29220d92426)
CF=/opt/homebrew/opt/cloudflared/bin/cloudflared

rm -f "$URLFILE"
: > "$LOG"

"$CF" tunnel --url http://127.0.0.1:8321 --no-autoupdate > "$LOG" 2>&1 &
CPID=$!

# 后台守望：等隧道地址出现后写入 .docs-tunnel-url
(
  for i in $(seq 1 90); do
    U=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG" 2>/dev/null | head -1)
    if [ -n "$U" ]; then
      echo "$U/?token=$TOKEN" > "$URLFILE"
      echo "[$(date '+%F %T')] tunnel url: $U" >> "$LOG"
      break
    fi
    sleep 1
  done
) &

wait $CPID
