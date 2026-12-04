# web-monitoring-lab

A small website on a Debian VM, served by nginx over HTTPS, published to the internet through a Cloudflare Tunnel with no open ports on my router, and watched by Uptime Kuma, which sends me a Telegram alert when something breaks. I ran four drills on it, three of them deliberate breakages, and wrote down what happened.

![Status page with all five monitors](screenshots/07-status-page.png)
![Telegram DOWN alerts during the nginx outage drill](screenshots/08-nginx-down-alert.png)
![The site loading on my phone over mobile data through the tunnel](screenshots/05-quick-tunnel-phone.jpeg)

## Architecture

Visitor (phone, browser)
| HTTPS, certificate issued by Cloudflare
v
Cloudflare edge <---- outbound-only connection opened by cloudflared on the VM
|
v
nginx :443 (my own TLS certificate, security headers)
|
/var/www/lab-site (+ /health)

Uptime Kuma (Docker, bound to 127.0.0.1:3001)
checks: https site, /health keyword, SSH port 22, ping, public tunnel URL
alerts: Telegram bot
Me --> SSH tunnel --> Uptime Kuma dashboard (port 3001 is never opened to the network)

## What I built

- **VM:** `web-server`, a Debian 13 clone of a minimal base VM on libvirt (NAT network). I chose it over cloning my hardened VM because only about 12 GB were free on the data disk.
- **Web server:** nginx with a static page and a `/health` endpoint that returns `ok`.
- **HTTPS:** a self-signed certificate with the VM address as a subject alternative name, HTTP redirected to HTTPS with a 301, TLS 1.2 and 1.3 only, and four security headers.
- **Firewall:** UFW with default deny incoming and only 22, 80 and 443 allowed. An nmap scan from the host confirms it.
- **Publishing:** a Cloudflare quick tunnel to `https://localhost:443`, tested from a phone on mobile data.
- **Monitoring:** Uptime Kuma v2 in Docker with a persistent volume, five monitors, a status page, and Telegram alerts.

## HTTPS explained

- **Certificate:** a public file saying "this public key belongs to this name". The browser reads it.
- **Private key:** a secret file that never leaves the server (mode 600, never committed to this repo).
- **Certificate authority:** a trusted third party that signs certificates. My certificate is self-signed, so no authority vouches for it. The traffic is encrypted, but the browser warns because it cannot check who I am.
- **Redirect and headers:** port 80 answers only with a 301 to HTTPS. `nosniff`, `X-Frame-Options`, `Referrer-Policy` and `Content-Security-Policy` are set on every HTTPS response. I left out HSTS on purpose: with a self-signed certificate it can lock a browser out if the certificate ever breaks.

More in [notes/https-explained.md](notes/https-explained.md).

## Outage drill results

All times are the VM clock (GMT). Telegram shows minutes only, so detection is "within 1 minute".

| Drill | What I broke | Detected | Fixed | Recovery alert |
|---|---|---|---|---|
| 1. Web server stopped | `systemctl stop nginx` at 23:48:50 | DOWN alerts at 23:49: three web monitors red (connection refused locally, 502 on the public URL). SSH and ping stayed green. | `systemctl start nginx` at 23:56:56 | UP at 23:57 |
| 2. Config typo | Removed one semicolon from the nginx config | `nginx -t` failed at once and named the file and line. `systemctl reload` refused. The site stayed up and no alert fired. | Put the semicolon back, tested, reloaded | Not needed |
| 3. Tunnel stopped | Ctrl+C on cloudflared at 00:35:49 | DOWN alert at 00:36, status 530, public monitor only. Local monitors stayed green. | Tunnel restarted at 00:38:32 with a new address, then edited the monitor URL | UP at 00:41 |
| 4. Certificate expiry | A check, not an outage | My certificate expires 3 Dec 2027 (`openssl x509 -checkend` passes). Uptime Kuma shows 89 days for the public certificate. | n/a | n/a |

Full logs with diagnoses are in [notes/outage-drills.md](notes/outage-drills.md).

## What I learned

- A status code tells me which side is broken: 502 meant the tunnel was fine and nginx was down, 530 meant Cloudflare had no tunnel to my VM.
- Always run `nginx -t` before reloading. A failed test stops the reload, so a typo never becomes an outage. nginx reports the line where it noticed the problem, so I also read the line before it.
- Check a monitor from where the monitor runs. Uptime Kuma runs in a container, so it must use the VM address, not `localhost`.
- A firewall that drops packets looks like a timeout, not "connection refused". That difference tells me whether something is blocking or nothing is listening.
- A browser can cache an old version of a page and make a working server look broken. An incognito window settles it quickly.
- The lab guide pointed to Uptime Kuma v1, which is no longer maintained, so I moved to v2. Documentation goes stale and the fix is to check it.

The full list of problems and fixes is in [notes/troubleshooting.md](notes/troubleshooting.md).

## What I would do next

- **Monitor from outside.** Uptime Kuma runs on the same machine it watches. If the VM dies, the monitor dies with it and nothing alerts me. A real setup runs monitoring on a separate host.
- **A named tunnel with my own domain**, so the public address stops changing and the public monitor does not need editing after every restart.
- **A trusted certificate** from Let's Encrypt instead of a self-signed one, so Uptime Kuma can track its expiry too. With TLS errors ignored, that checkbox is disabled. Until then, a cron job could run `openssl x509 -checkend` and alert on a failing exit code.
- **fail2ban** for nginx, and a log report with goaccess.

## Repo layout

README.md
site/ the web page
configs/ nginx server block, UFW rules, the Uptime Kuma run command
notes/ build notes, outage drills, troubleshooting, monitors, HTTPS and tunnel explanations
screenshots/ proof for every step, named by step number


The build history is kept as one branch per step (`step/01-prepare` to `step/08-outage-drills`).

## One-line summary

Deployed an nginx web server with TLS, HTTP-to-HTTPS redirect and security headers, published it securely through a Cloudflare Tunnel, and monitored it with Uptime Kuma and Telegram alerts, with documented outage drills.
