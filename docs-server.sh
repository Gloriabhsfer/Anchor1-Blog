#!/bin/bash
# Anchor 1 文档站分享服务管理脚本
# 用法:
#   ./docs-server.sh start      启动服务（已装 launchd 则走常驻，崩溃/重启自动拉起）
#   ./docs-server.sh stop       停止服务
#   ./docs-server.sh restart    重启服务
#   ./docs-server.sh status     查看状态
#   ./docs-server.sh url        只打印当前分享链接（IP 变化后重发用）
#   ./docs-server.sh install    注册 launchd 常驻服务（推荐，开机自启 + 崩溃自愈）
#   ./docs-server.sh uninstall  移除 launchd 常驻服务
#
# 访问口令保存在 .docs-token（已 gitignore），删除后 restart 会换新口令。

set -e
cd "$(dirname "$0")"

PORT=8321
HOST=0.0.0.0
PID_FILE=.docs-server.pid
LOG_FILE=.docs-server.log
TOKEN_FILE=.docs-token
DEFAULT_TOKEN=5121e29220d92426   # 首次使用沿用的口令，删除 .docs-token 可换
LABEL=tech.archon.anchor-docs
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

# 读取或生成访问口令
if [ -f "$TOKEN_FILE" ]; then
  TOKEN=$(cat "$TOKEN_FILE")
else
  TOKEN="$DEFAULT_TOKEN"
  echo "$TOKEN" > "$TOKEN_FILE"
fi

# 当前内网 IP（en0 优先，取不到再试 en1）
lan_ip() {
  ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "127.0.0.1"
}

agent_installed() { [ -f "$PLIST" ]; }
agent_loaded() { launchctl list "$LABEL" >/dev/null 2>&1; }
is_running() { [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; }
port_busy() { lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; }

print_url() {
  echo "固定地址:  http://$(scutil --get LocalHostName).local:$PORT/?token=$TOKEN  （推荐发这个，IP 变了也有效）"
  echo "内网链接:  http://$(lan_ip):$PORT/?token=$TOKEN  （DHCP 会变）"
  echo "本机预览:  http://127.0.0.1:$PORT/?token=$TOKEN"
}

# 解析可直接执行的真实 node 二进制（PATH 上的 node 可能是依赖桌面环境的 shim，
# launchd 下不可用；按候选顺序取第一个能跑 --version 的）
resolve_node() {
  local c
  for c in \
    "${KIMI_DESKTOP_RUNTIME_NODE:+$KIMI_DESKTOP_RUNTIME_NODE}" \
    "/Applications/Kimi.app/Contents/Resources/resources/runtime/tool-node/bin/node" \
    "/opt/homebrew/bin/node" \
    "/usr/local/bin/node" \
    "$(command -v node 2>/dev/null)"; do
    [ -n "$c" ] || continue
    # shim 脚本在缺少环境变量时会失败，必须实际执行验证
    if [ -x "$c" ] && "$c" --version >/dev/null 2>&1; then
      echo "$c"; return 0
    fi
  done
  return 1
}

# 前台运行（供 launchd 调用，也可手动调试用）
run_foreground() {
  local node_bin
  node_bin=$(resolve_node) || { echo "找不到可用的 node 二进制" >&2; exit 1; }
  export AWBM_TOKEN="$TOKEN" PORT="$PORT" HOST="$HOST"
  exec "$node_bin" serve.mjs --port "$PORT" --host "$HOST" >> "$LOG_FILE" 2>&1
}

case "${1:-start}" in
  run)  # 内部使用：launchd 以前台方式运行
    run_foreground
    ;;
  install)
    mkdir -p "$HOME/Library/LaunchAgents"
    cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$PWD/docs-server.sh</string>
    <string>run</string>
  </array>
  <key>WorkingDirectory</key><string>$PWD</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>5</integer>
</dict>
</plist>
EOF
    # 若手动方式正在运行，先停掉再交给 launchd
    if is_running; then kill "$(cat "$PID_FILE")" 2>/dev/null || true; rm -f "$PID_FILE"; sleep 1; fi
    launchctl unload "$PLIST" 2>/dev/null || true
    launchctl load -w "$PLIST"
    sleep 1
    if port_busy; then
      echo "已注册 launchd 常驻服务（$LABEL）：开机自启 + 崩溃自动重启"
      print_url
    else
      echo "注册后服务未起来，日志如下：" >&2
      tail -20 "$LOG_FILE" >&2
      exit 1
    fi
    ;;
  uninstall)
    if agent_installed; then
      launchctl unload "$PLIST" 2>/dev/null || true
      rm -f "$PLIST"
      echo "已移除 launchd 常驻服务（$LABEL）"
    else
      echo "未安装 launchd 服务"
    fi
    ;;
  start)
    if agent_installed; then
      if agent_loaded && port_busy; then
        echo "常驻服务已在运行"; print_url; exit 0
      fi
      launchctl load -w "$PLIST" 2>/dev/null || launchctl kickstart "gui/$(id -u)/$LABEL"
      sleep 1; echo "已通过 launchd 启动"; print_url; exit 0
    fi
    if is_running || port_busy; then
      echo "服务已在运行"; print_url; exit 0
    fi
    local_node=$(resolve_node) || { echo "找不到可用的 node 二进制" >&2; exit 1; }
    AWBM_TOKEN="$TOKEN" nohup "$local_node" serve.mjs --port "$PORT" --host "$HOST" > "$LOG_FILE" 2>&1 &
    echo $! > "$PID_FILE"
    sleep 1
    if is_running; then
      echo "已启动（PID $(cat "$PID_FILE")，日志 $LOG_FILE；建议执行 ./docs-server.sh install 注册常驻）"
      print_url
    else
      echo "启动失败，日志如下：" >&2; cat "$LOG_FILE" >&2; exit 1
    fi
    ;;
  stop)
    if agent_installed; then
      launchctl unload "$PLIST" 2>/dev/null && echo "已停止（launchd 常驻服务已卸载运行；start 可再次拉起）" || echo "服务未在运行"
      exit 0
    fi
    if is_running; then
      kill "$(cat "$PID_FILE")" && echo "已停止（PID $(cat "$PID_FILE")）"
    else
      echo "服务未在运行"
    fi
    rm -f "$PID_FILE"
    ;;
  restart)
    if agent_installed; then
      launchctl kickstart -k "gui/$(id -u)/$LABEL"
      sleep 1; echo "已重启"; print_url; exit 0
    fi
    "$0" stop || true
    "$0" start
    ;;
  status)
    if agent_installed; then
      if port_busy; then echo "运行中（launchd 常驻：$LABEL）"; print_url
      else echo "已安装但当前未运行"; exit 1; fi
      exit 0
    fi
    if is_running; then echo "运行中（PID $(cat "$PID_FILE")，手动模式）"; print_url
    else echo "未运行"; exit 1; fi
    ;;
  url)
    print_url
    ;;
  *)
    echo "未知命令: $1（可用: start / stop / restart / status / url / install / uninstall）" >&2
    exit 1
    ;;
esac
