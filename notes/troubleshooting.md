# Troubleshooting log

## 1. sudo: unable to resolve host web-server
- Symptom: sudo printed "unable to resolve host" right after hostnamectl set-hostname.
- Cause: /etc/hosts still had the old name debian-base on the 127.0.1.1 line.
- Fix: sudo sed -i 's/debian-base/web-server/g' /etc/hosts, then reboot.

## 2. SSH: REMOTE HOST IDENTIFICATION HAS CHANGED
- Symptom: ssh refused to connect to 192.168.122.10 after I regenerated the VM host keys.
- Cause: an old entry for the same IP (an earlier VM) was in ~/.ssh/known_hosts.
- Fix: ssh-keygen -R 192.168.122.10, then accept the new fingerprint after comparing it with the one in the warning.

## 3. nginx -t failed: "server_tokens" directive is duplicate
- Symptom: nginx -t failed and the reload did not run, so the old config kept serving.
- Cause: server_tokens off was already set in /etc/nginx/nginx.conf. I added it a second time in the site file.
- Fix: removed it from the site file. grep -rn server_tokens /etc/nginx/ confirmed it lives in one place.
- Lesson: nginx -t before every reload. A failed test stops the reload and the site stays up.

## 4. Host could not reach the VM: No route to host
- Symptom: ssh to the VM failed the next morning.
- Cause: the VM was shut off after a host restart. The libvirt network was fine.
- Fix: virsh start web-server. nginx and the certificate came back with it.

## 5. Uptime Kuma showed "This version is outdated"
- Symptom: the dashboard warned that version 1.23.17 is no longer maintained.
- Cause: the lab doc says louislam/uptime-kuma:1, and v1 no longer gets fixes.
- Fix: no data worth keeping, so I removed the container, its volume and the v1 image, then started louislam/uptime-kuma:2-slim. Command in configs/uptime-kuma-run.sh.

## 6. Uptime Kuma Create button did nothing
- Symptom: the setup page loaded but Create had no effect, and the SSH tunnel tab printed "connect failed: Connection refused" many times.
- Cause: the browser was showing a cached copy of the old v1 setup form. The v2 server was waiting for a database choice first.
- Fix: an incognito window showed the real v2 page (database choice, SQLite). Hard refresh with Ctrl+Shift+R in the normal window.

## 7. Commands after an interactive command did not run
- Symptom: ssh, exit and curl pasted as one block. Only the ssh ran.
- Cause: the passphrase prompt swallowed the pasted lines.
- Fix: run commands that ask for a password or passphrase on their own.

## 8. Certificate Expiry Notification is greyed out
- Symptom: the checkbox could not be ticked on web-https-local. Pausing the monitor did not help (and left it unmonitored until I resumed it).
- Cause: Ignore TLS/SSL errors is ticked, which disables expiry tracking.
- Fix: track expiry on web-public instead (Cloudflare certificate), and check my own certificate from the VM with openssl x509 -checkend.
