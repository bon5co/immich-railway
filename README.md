# immich-railway

Railway wrapper images for [Immich](https://immich.app), used by the
[Immich Railway template](https://railway.com/deploy). Both images are rolling
major-line tags, rebuilt every Monday by GitHub Actions.

## `ghcr.io/bon5co/immich-railway:3` (and `:latest`)

`FROM ghcr.io/immich-app/immich-server:v3` plus two Railway fixes:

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

## `ghcr.io/bon5co/immich-postgres-railway:19` (and `:latest`)

`ghcr.io/immich-app/postgres` publishes only `<pg-major>-vectorchord<version>`
tags and no bare major tag, so this image carries the line itself. The weekly
build resolves the newest `19-vectorchord1.x.y` tag and builds `postgres/Dockerfile`
on it. Immich documents Postgres `>= 14, < 20` and VectorChord `>= 0.3, < 2.0`,
and the workflow stays inside both ranges. The image is otherwise unchanged:
`PGDATA=/var/lib/postgresql/data`, `VOLUME /var/lib/postgresql`, so mount the
Railway volume at `/var/lib/postgresql`.

Machine learning, media location (`/data`) and Redis are configured by the
template, not these images.
