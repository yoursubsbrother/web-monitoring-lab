# Cloudflare Tunnel notes

- Why a tunnel is safer than port forwarding: the VM makes an outbound connection to Cloudflare, so nothing inbound is opened on my router. Visitors reach Cloudflare, and Cloudflare sends their requests back down the connection the VM already opened.
- Command used: cloudflared tunnel --url https://localhost:443 --no-tls-verify. I pointed it at port 443 because port 80 only redirects. --no-tls-verify is needed because my own certificate is self-signed, so cloudflared cannot verify it.
- Result: a temporary address on trycloudflare.com with a certificate Cloudflare issues, so browsers show no warning. The same site over my own self-signed certificate gives the warning.
- Tested from a phone on mobile data, so the request really came through the internet and not my home network.
- nginx logs show 127.0.0.1 as the client for every public request, because cloudflared connects to nginx locally. The real visitor address is not in these logs.
- A quick tunnel has no uptime guarantee and the address changes every time it restarts. Fine for learning, not for production.
- Named tunnel (milestone 5.3) skipped: it needs a domain. Future work.
