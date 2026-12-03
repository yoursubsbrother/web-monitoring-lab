#!/bin/sh
# Uptime Kuma v2 (slim), bound to loopback only, data in a named Docker volume.
# Reached through an SSH tunnel: ssh -L 3001:127.0.0.1:3001 web-server
docker run -d --restart=always -p 127.0.0.1:3001:3001 -v uptime-kuma:/app/data --name uptime-kuma louislam/uptime-kuma:2-slim
