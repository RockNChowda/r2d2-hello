#!/bin/sh
# One HTTP request per connection (tcpsvd forks this). Implements the watcher contract:
#   GET /healthz          200 "ok" when /data is writable, else 503
#   GET /metrics          Prometheus text; app_needs_agent{reason} is 1 when /data/needs-agent exists
#   GET /agent/status     bearer-token API (AGENT_TOKEN from the host env file)
#   POST /agent/resolve   clears the needs-agent flag
#   GET /                 the static page
# The needs-agent flag is the file /data/needs-agent; its first line is the reason (a short slug).
FLAG=/data/needs-agent
VERSION=$(cat /version 2>/dev/null || echo dev)

reply() { # status text, content-type, body
  len=$(printf %s "$3" | wc -c)
  printf 'HTTP/1.0 %s\r\nContent-Type: %s\r\nContent-Length: %s\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n%s' "$1" "$2" "$len" "$3"
}

reason() { # sanitized slug, never anything else on the metrics line
  r=$(head -n1 "$FLAG" 2>/dev/null | tr -d '\r\n' | tr 'A-Z' 'a-z' | tr -c 'a-z0-9_-' '_' | cut -c1-40)
  echo "${r:-unspecified}"
}

read -t 5 -r line || exit 0
method=${line%% *}
rest=${line#* }
path=${rest%% *}
path=${path%%\?*}
auth=""
while read -t 5 -r h; do
  h=$(printf %s "$h" | tr -d '\r')
  [ -z "$h" ] && break
  case $h in [Aa]uthorization:*) auth=${h#*:}; auth=${auth# } ;; esac
done

authorized() {
  [ -n "${AGENT_TOKEN:-}" ] || return 2
  # Compare sha256 digests of both sides (fixed length), not the raw strings.
  a=$(printf %s "$auth" | sha256sum)
  b=$(printf %s "Bearer $AGENT_TOKEN" | sha256sum)
  [ "$a" = "$b" ]
}

case "$method $path" in
  "GET /healthz")
    if [ -w /data ]; then reply "200 OK" text/plain "ok
"; else reply "503 Service Unavailable" text/plain "data not writable
"; fi ;;
  "GET /metrics")
    if [ -e "$FLAG" ]; then v=1; r=$(reason); else v=0; r=none; fi
    reply "200 OK" "text/plain; version=0.0.4; charset=utf-8" "# HELP app_needs_agent 1 when an agent should look at this app; reason says why (none when 0).
# TYPE app_needs_agent gauge
app_needs_agent{reason=\"$r\"} $v
# HELP app_info Build information.
# TYPE app_info gauge
app_info{version=\"$VERSION\"} 1
" ;;
  "GET /agent/status"|"POST /agent/resolve")
    authorized; rc=$?
    if [ $rc = 2 ]; then reply "503 Service Unavailable" application/json '{"error":"agent API disabled: no AGENT_TOKEN"}
'; exit 0; fi
    if [ $rc != 0 ]; then reply "401 Unauthorized" application/json '{"error":"bad or missing bearer token"}
'; exit 0; fi
    if [ "$method" = POST ]; then
      rm -f "$FLAG"
      reply "200 OK" application/json '{"resolved":true}
'
    else
      if [ -e "$FLAG" ]; then n=true; r=$(reason); else n=false; r=none; fi
      reply "200 OK" application/json "{\"app\":\"r2d2-hello\",\"version\":\"$VERSION\",\"needs_agent\":$n,\"reason\":\"$r\"}
"
    fi ;;
  "GET /"|"GET /index.html")
    reply "200 OK" text/html "$(cat /www/index.html)
" ;;
  *) reply "404 Not Found" text/plain "not found
" ;;
esac
