# web-server VM build notes

- Cloned from debian-base (2.5 GB) instead of the hardened Project 1 VM (11 GB on disk), because only 12 GB were free on /mnt/data.
- Clone command: sudo /usr/bin/python3 /usr/bin/virt-clone --connect qemu:///system --original debian-base --name web-server --file /mnt/data/vms/web-server.qcow2
- New identity: hostname web-server, /etc/hosts fixed with sed, SSH host keys regenerated, new machine-id.
- sudo printed "unable to resolve host" until /etc/hosts was fixed. Normal after hostnamectl, because the old name was still in /etc/hosts.
- The host reported a changed host key for 192.168.122.10 (an old entry from an earlier VM). Removed with ssh-keygen -R.
- Network: default NAT network, enp1s0, 192.168.122.10/24, internet OK.
- Snapshot 01-ready taken with the VM powered off.

## Step 2: nginx
- Installed nginx and curl. UFW is not installed on the clone yet, so nothing blocked port 80. It gets installed in Step 4.
- Site in /var/www/lab-site (index.html and a health file containing ok), owned by www-data.
- Server block /etc/nginx/sites-available/lab-site, linked into sites-enabled, default site removed.
- Ran nginx -t before every reload.
- /health returns 200 with ok, a missing page returns 404.
- Snapshot 02-site-live taken with the VM powered off.

## Step 3: HTTPS
- Self-signed certificate (RSA 2048, 365 days) with SAN web-server.lab and 192.168.122.10, key in /etc/ssl/private/lab-site.key (mode 600), never committed.
- Port 80 returns a 301 to https. Port 443 serves the site with TLS 1.2 and 1.3 only.
- Added X-Content-Type-Options, X-Frame-Options, Referrer-Policy and Content-Security-Policy headers.
- server_tokens off is already set in /etc/nginx/nginx.conf. Setting it again in the site file made nginx -t fail with a duplicate directive error, and the failed test stopped the reload, so the old config kept running.
- HSTS left out on purpose: with a self-signed certificate it would lock the browser into a broken state if the certificate ever failed.
- The VM was shut off the next morning (host restart). The config and certificate survived, and nginx started on boot.
- Snapshot 03-https taken with the VM powered off.

## Step 4: Firewall
- Installed UFW. Default policy: deny incoming, allow outgoing. Allowed only 22/tcp, 80/tcp and 443/tcp, added before enabling so the SSH session survived.
- Verified from the host: SSH login, HTTPS 200 and HTTP 301 all still work with UFW on.
- Blocked-port test: port 8080 (a throwaway python3 http.server) timed out from the host. UFW drops packets silently, so the client sees a timeout, not "connection refused". The kernel log shows each drop as UFW BLOCK with SRC, DPT and PROTO.
- Opened 8080 with ufw allow, curl returned 200 from SimpleHTTP, then removed the rule with ufw delete and confirmed it was blocked again. The firewall rule, not the service, decides who can connect.
- Final rules saved in configs/ufw-status.txt.
- Snapshot 04-secured taken with the VM powered off.

## Step 5: Cloudflare quick tunnel
- Installed cloudflared 2026.11.2 from the .deb, downloaded with curl because curl is already on the VM.
- Quick tunnel to https://localhost:443 with --no-tls-verify. The public site loaded on a phone on mobile data. /health worked through the tunnel.
- The UDP receive buffer warning in the cloudflared output is harmless.
- Tunnel stopped after testing. A new one is needed for the public monitor in Step 7.
- Snapshot 05-published taken with the VM powered off.

## Step 6: Uptime Kuma
- Installed docker.io from the Debian repository, enabled at boot, tested with hello-world.
- The lab doc says louislam/uptime-kuma:1, but v1 is no longer maintained. The dashboard showed an outdated-version warning. I removed the container and its volume (only an empty admin account existed, so no migration) and started again on louislam/uptime-kuma:2-slim. Command saved in configs/uptime-kuma-run.sh.
- Bound to 127.0.0.1:3001, with no UFW rule for 3001. From the host, curl to port 3001 times out. I reach the dashboard through an SSH tunnel: ssh -L 3001:127.0.0.1:3001 web-server.
- Data lives in the named volume uptime-kuma, not in the container.
- Database choice in the v2 setup: SQLite, the lightest option for a 1 GB VM.
- The browser kept showing a cached copy of the old v1 setup form, so the Create button did nothing. An incognito window showed the real v2 page.
- Persistence test: docker restart uptime-kuma, then the login page appeared (not setup), so the admin account survived.
- Snapshot 06-uptime-kuma taken with the VM powered off.
- Volume check: docker volume inspect uptime-kuma shows Mountpoint /var/lib/docker/volumes/uptime-kuma/_data. The data is stored there on the VM disk, outside the container.

## Step 7: Monitors and Telegram
- Created a Telegram bot with BotFather, messaged it once, and got my chat ID from userinfobot. Test message arrived. The token stays in Uptime Kuma only.
- Five monitors and a status page, described in notes/monitors.md. All green after about 5 minutes.
- No snapshot for this step, to keep the quick tunnel alive for the outage drills.

## Step 8: Outage drills
- Four drills, documented with times in notes/outage-drills.md: nginx stopped, config typo caught by nginx -t, tunnel stopped, certificate expiry.
- Telegram alerts arrived within a minute of each failure. The tunnel was stopped at the end and web-public paused, because a quick tunnel address does not survive a restart.
- Snapshot 08-drills-done taken with the VM powered off.
