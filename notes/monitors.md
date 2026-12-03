# Uptime Kuma monitors

All five check every 60 seconds and send alerts to Telegram. The bot token and chat ID are stored only in Uptime Kuma, never in this repo.

- web-https-local: HTTP(s) to https://192.168.122.10, TLS errors ignored (self-signed certificate).
- web-health-keyword: HTTP(s) Keyword to https://192.168.122.10/health, keyword ok, TLS errors ignored.
- ssh-port: TCP port 22 on 192.168.122.10.
- vm-ping: ping to 192.168.122.10.
- web-public: HTTP(s) to the temporary trycloudflare.com address, which watches the tunnel path. A quick tunnel gets a new address on every restart, so this monitor must be edited each time.

Uptime Kuma uses the VM address and not localhost, because it runs inside a Docker container and localhost there means the container itself.
The status page Lab Status lives on the same loopback-only port, so it is reachable only through the SSH tunnel.
