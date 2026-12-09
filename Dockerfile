# upstream: immich-app/immich
FROM ghcr.io/immich-app/immich-server:v3

# Railway wrapper for Immich.
#
# Why this image exists (differentiators the marketplace listings miss):
#   1. Stock Immich exposes POST /api/auth/admin-sign-up with no authentication.
#      The first stranger to reach the public URL claims the instance as admin and
#      the loss is permanent (upstream has no env var or non-interactive CLI to
#      seed an admin). We seed the admin over loopback BEFORE the public port ever
#      opens, and re-apply the password on every boot so a redeploy is a working
#      password reset.
#   2. The public port must not serve a request until the admin exists, so Immich
#      binds 127.0.0.1 and a thin nginx opens $PORT only after seeding.
#
# Everything else (cgroup CPU sizing, /data media autodetect, forward-only
# migrations) upstream already handles; see railway-entrypoint.sh.

USER root

RUN apt-get update \
  && apt-get install -y --no-install-recommends nginx \
  && rm -rf /var/lib/apt/lists/*

COPY railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh
COPY rotate-admin.cjs      /usr/local/bin/rotate-admin.cjs
COPY nginx.conf.template   /etc/nginx/railway.conf.template

RUN chmod +x /usr/local/bin/railway-entrypoint.sh

# Immich autodetects its media dir over ['/data','/usr/src/app/upload']; pin it so
# a mount anywhere is unambiguous.
ENV IMMICH_MEDIA_LOCATION=/data

ENTRYPOINT ["tini", "--", "/usr/local/bin/railway-entrypoint.sh"]
