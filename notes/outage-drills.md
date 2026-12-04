# Outage drill log

## Drill 1: web server stopped (nginx)
- Date: 3 December 2026. Times are the VM clock and the Telegram message timestamps (minute precision).
- Cause: sudo systemctl stop nginx at 23:48:50.
- Detected: DOWN alerts in Telegram at 23:49 (within 1 minute of the failure).
- Which monitors reacted: web-https-local and web-health-keyword (connect ECONNREFUSED on 192.168.122.10:443) and web-public (status code 502 from Cloudflare). ssh-port and vm-ping stayed green. The status page showed Partially Degraded Service.
- Diagnosis: systemctl status nginx showed inactive (dead) since 23:48:50. journalctl -u nginx showed a clean stop (Deactivated successfully, exit status 0), so a deliberate stop and not a crash.
- Fix: sudo systemctl start nginx at 23:56:56.
- Recovered: UP alerts in Telegram at 23:57 for all three monitors.
- Downtime: about 8 minutes (23:48:50 to 23:56:56), almost all of it spent writing this down, not detecting it.
- Lesson: ECONNREFUSED means nothing is listening, which is different from a timeout (a firewall dropping packets). A 502 from the public monitor means the tunnel is up but the web server behind it is not.

## Drill 2: configuration typo (missing semicolon)
- Cause: removed the semicolon after "index index.html" in /etc/nginx/sites-available/lab-site on purpose.
- nginx -t: [emerg] directive "index" is not terminated by ";" in /etc/nginx/sites-enabled/lab-site:23, then "test failed". The path says sites-enabled because that is a symlink to the same file.
- The error pointed at line 23, but the typo was on line 21. nginx reports the line where it noticed the problem (the next directive). Look at the line before the one it names.
- systemctl reload nginx refused: "Job for nginx.service failed", exit code 1.
- The site stayed up: curl -kI https://localhost still returned 200 OK, because nginx kept running the old, working config in memory.
- No alert and all monitors stayed green, because the site was never down.
- Fix: put the semicolon back, then nginx -t && systemctl reload nginx, curl returned 200, systemctl is-active nginx returned active.
- Lesson: I always run nginx -t before reloading. A failed test stops the reload, and a typo never becomes an outage.

## Drill 3: tunnel stopped (public path broken)
- Cause: Ctrl+C on cloudflared at 00:35:49Z (VM clock, GMT).
- Detected: web-public DOWN alert in Telegram at 00:36, text "Request failed with status code 530" (within 1 minute).
- Which monitors reacted: only web-public. web-https-local, web-health-keyword, ssh-port and vm-ping stayed green the whole time.
- What it tells me: the web server and the VM are healthy. Only the path from the internet to the VM is broken.
- 502 versus 530: in Drill 1 (nginx stopped) the public monitor said 502, meaning the tunnel was up and the web server behind it was dead. Here it said 530, meaning Cloudflare had no tunnel connection to my VM. The status code tells me which side is broken.
- Restart: cloudflared started again at 00:38:32Z and registered at 00:38:37Z, with a new address (new-additionally-utah-heading.trycloudflare.com). The old address is dead for good.
- Recovery: web-public stayed red until I edited its URL in Uptime Kuma. UP alert at 00:41.
- Limitation: a quick tunnel gets a new address on every restart, so the public monitor must be edited by hand each time. A named tunnel with my own domain would keep a fixed address.

## Drill 4: certificate expiry
- The Certificate Expiry Notification checkbox is greyed out on web-https-local. That monitor must ignore TLS errors for my self-signed certificate, and Uptime Kuma disables expiry tracking when TLS errors are ignored. So I cannot watch my own certificate with Uptime Kuma.
- web-public uses Cloudflare's certificate and does support it. Cert Exp. shows 2027-03-03 (89 days). I enabled the expiry notification on web-public.
- My own certificate, checked from the VM: openssl x509 -in /etc/ssl/certs/lab-site.crt -noout -enddate gives Dec 3 00:09:56 2027 GMT. openssl x509 -noout -checkend 2592000 (30 days) printed "Certificate will not expire", exit code 0. A cron job could run this and alert on exit code 1.
- Why it matters: expired certificates are one of the most common surprise outages. They expire on a fixed date nobody remembers, everything works until the moment it does not, and then every visitor gets a browser error. The fix is to monitor expiry and alert days ahead.
