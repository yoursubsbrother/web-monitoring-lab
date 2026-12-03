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
