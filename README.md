# immich-railway

Railway wrapper image for [Immich](https://immich.app) v3.1.0, used by the
[Immich Railway template](https://railway.com/deploy).

`FROM ghcr.io/immich-app/immich-server:v3.1.0` plus two Railway fixes:

1. **Anonymous admin claim is closed.** Stock Immich serves
   `POST /api/auth/admin-sign-up` with no authentication, so the first stranger
   to reach the public URL claims the instance as admin — permanently, since
   upstream has no env var or non-interactive CLI to seed one. This image seeds
   the admin over loopback from `IMMICH_ADMIN_EMAIL` / `IMMICH_ADMIN_PASSWORD`
   **before the public port opens**, and re-applies the password on every boot
   (a redeploy is a working password reset), refusing to boot on an empty
   password.
2. **The public port stays shut until the admin exists.** Immich binds
   `127.0.0.1`; a thin nginx opens `$PORT` only after seeding, and proxies large
   uploads and the socket.io websocket unchanged.

Machine learning, media location (`/data`), Postgres and Redis are configured by
the template, not this image. Built and pushed to
`ghcr.io/bon5co/immich-railway:3.1.0` by GitHub Actions.
