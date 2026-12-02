# nginx access log, field by field

Real line from this lab (browser request from the host):

192.168.122.1 - - [02/Dec/2026:23:49:38 +0000] "GET / HTTP/1.1" 200 265 "-" "Mozilla/5.0 (X11; Linux x86_64) ... Chrome/158.0.0.0 Safari/537.36"

- 192.168.122.1: client IP. This is the host machine, seen through the libvirt NAT bridge.
- First "-": remote identity (ident). Almost never used, always a dash.
- Second "-": authenticated user. A dash because the site has no login.
- [02/Dec/2026:23:49:38 +0000]: time of the request, with the timezone offset.
- "GET / HTTP/1.1": the request: method, path, protocol version.
- 200: status code. 200 is success, 404 not found, 403 forbidden.
- 265: size of the response body in bytes.
- "-" (first quoted): referer, the page that linked here. A dash when there is none.
- Last quoted string: user agent. It tells which program made the request (Chrome, or curl for my tests).

# nginx error log

2026/12/02 23:55:40 [error] directory index of "/var/www/lab-site/empty/" is forbidden, client: 127.0.0.1, request: "HEAD /empty/ HTTP/1.1"

- A plain 404 appears only in access.log, because a missing file is not a server error.
- A folder with no index file gives a 403, and nginx logs the reason in error.log.
- The access log says what happened. The error log says why.
