# Rolling Postgres 19 + VectorChord image for the Immich Railway template.
#
# ghcr.io/immich-app/postgres publishes only <pg-major>-vectorchord<version> tags (every tag
# names an exact VectorChord release; there is no bare :19), so the major line lives here:
# ARG IMMICH_PG_TAG names it, and the scheduled build (.github/workflows/publish.yml) passes the
# newest 19-vectorchord1.x.y tag, then pushes ghcr.io/bon5co/immich-postgres-railway:19.
#
# Immich documents "Postgres >= 14, < 20" and "VectorChord >= 0.3, < 2.0"
# (docs/docs/administration/postgres-standalone.md in immich-app/immich), so the workflow only
# ever resolves a tag inside both ranges.
#
# Local build: docker build --build-arg IMMICH_PG_TAG=19-vectorchord1.5.0 postgres
#
# The image keeps upstream's PGDATA=/var/lib/postgresql/data and VOLUME /var/lib/postgresql, so
# a Railway volume mounted at /var/lib/postgresql holds the data directory and lost+found stays
# outside it.
# upstream: immich-app/immich
ARG IMMICH_PG_TAG=19
FROM ghcr.io/immich-app/postgres:${IMMICH_PG_TAG}
ARG IMMICH_PG_TAG
LABEL org.opencontainers.image.base.name="ghcr.io/immich-app/postgres:${IMMICH_PG_TAG}"

# First-boot settings the Railway template needs, baked here and not published as template
# variables (a literal template variable reaches the deployer as a blank required field).
# The data directory stays at upstream's PGDATA, so no PGDATA is set.
ENV POSTGRES_USER=postgres \
    POSTGRES_DB=immich \
    POSTGRES_INITDB_ARGS=--data-checksums
