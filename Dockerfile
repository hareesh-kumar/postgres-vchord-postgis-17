# PostgreSQL 17 + pgvector + VectorChord, maintained by Immich.
# Stay on 17: a newer major version cannot use an existing 17 data folder.
FROM ghcr.io/immich-app/postgres:17-vectorchord1.5.0-pgvector0.8.7

# Must match the versions in the image tag above
ARG PGVECTOR_VERSION=0.8.7
ARG VCHORD_VERSION=1.5.0
ARG POSTGIS_VERSION=3.7.1

# -------------------
# Install PostGIS (Dawarich, AdventureLog)
# -------------------
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       "postgresql-17-postgis-3=${POSTGIS_VERSION}+*" \
       "postgresql-17-postgis-3-scripts=${POSTGIS_VERSION}+*" \
    && rm -rf /var/lib/apt/lists/*

# -------------------
# Stop the build if an extension is missing or has the wrong version
# -------------------
COPY check-extensions.sh /tmp/check-extensions.sh
RUN bash /tmp/check-extensions.sh "$PGVECTOR_VERSION" "$VCHORD_VERSION" "$POSTGIS_VERSION" \
    && rm /tmp/check-extensions.sh

# -------------------
# Create the extensions in a brand-new database (skipped if data already exists)
# -------------------
COPY init-extensions.sql /docker-entrypoint-initdb.d/01-init-extensions.sql

# POSTGRES_USER, POSTGRES_PASSWORD and POSTGRES_DB come from the compose file.
