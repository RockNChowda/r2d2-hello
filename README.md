# r2d2-hello

Test app for the homelab's pull-based deploy path, and the **reference implementation of the watcher
contract** (`software/services/monitoring/WATCHER-CONTRACT.md` in the vault; `CONTRACT.md` in
r2d2-apps/apps/r2d2-hello). Serves a static page on :8080 and writes one file to `/data`.
Tags: `v1` works (no contract); `v2` adds `/healthz`, `/metrics` (`app_needs_agent`) and `/agent/*`;
`v0-broken` never passes its healthcheck (proves rollback).

Try it locally (the flag is the file `/data/needs-agent`; first line = reason):

    docker build -t r2d2-hello:test . && mkdir -p /tmp/hello-data
    docker run --rm -p 8080:8080 -v /tmp/hello-data:/data -e AGENT_TOKEN=test r2d2-hello:test
    curl localhost:8080/healthz; curl localhost:8080/metrics
    echo disk-full > /tmp/hello-data/needs-agent; curl localhost:8080/metrics
    curl -H 'Authorization: Bearer test' localhost:8080/agent/status
    curl -X POST -H 'Authorization: Bearer test' localhost:8080/agent/resolve
