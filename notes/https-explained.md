# HTTPS basics

- Certificate: a public file that says "this public key belongs to this name". The browser reads it to know who it is talking to.
- Private key: a secret file that stays on the server (/etc/ssl/private/lab-site.key, mode 600). Only the owner of the key can prove the certificate is theirs.
- Certificate authority (CA): a trusted third party that signs certificates. Browsers ship with a list of CAs they trust.
- My certificate is self-signed: I signed it myself, so no CA vouches for it. The traffic is still encrypted, but the browser cannot check who I am, so it shows a warning.
