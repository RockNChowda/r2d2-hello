#!/bin/sh
# Records first-start time in /data (so backups have something real), then serves on :8080
# (static page + the watcher contract) with one forked handler per connection.
# The BROKEN build never starts the server: its healthcheck fails, which proves rollback.
[ -f /data/first-start.txt ] || date -u > /data/first-start.txt 2>/dev/null
if [ "$(cat /broken)" = 1 ]; then exec sleep infinity; fi
exec tcpsvd -c 20 0.0.0.0 8080 /handler.sh
