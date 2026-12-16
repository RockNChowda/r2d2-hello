#!/bin/sh
# Records first-start time in /data (so backups have something real), then serves /www on :8080.
# The BROKEN build never starts the server: its healthcheck fails, which proves rollback.
[ -f /data/first-start.txt ] || date -u > /data/first-start.txt 2>/dev/null
if [ "$(cat /broken)" = 1 ]; then exec sleep infinity; fi
exec httpd -f -p 8080 -h /www
