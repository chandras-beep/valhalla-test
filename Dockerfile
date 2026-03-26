# ==========================================
# Stage 1 — Build tiles for FULL INDIA
# ==========================================
FROM ghcr.io/valhalla/valhalla:latest AS builder

WORKDIR /data

# Full India extract (Geofabrik)
ARG OSM_URL=https://download.geofabrik.de/asia/india/southern-zone-latest.osm.pbf

RUN apt-get update && \
    apt-get install -y wget ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Download OSM extract (region or country)
RUN wget -O source.osm.pbf "$OSM_URL"

# Generate Valhalla config
RUN valhalla_build_config \
      --mjolnir-tile-dir /data/valhalla \
      --mjolnir-admin /data/valhalla/admin.sqlite \
      --mjolnir-traffic-extract "" \
      > /data/valhalla.json

# Admin DB (time zones / borders); must exist where mjolnir.admin points in valhalla.json
RUN valhalla_build_admins -c /data/valhalla.json /data/source.osm.pbf

# Build routing tiles (CPU + RAM intensive; full India often needs high Docker memory limits)
RUN valhalla_build_tiles -c /data/valhalla.json /data/source.osm.pbf

# ==========================================
# Stage 2 — Runtime image
# ==========================================
FROM ghcr.io/valhalla/valhalla:latest

WORKDIR /data

# Copy tiles + config from builder
COPY --from=builder /data /data

COPY healthz.py /data/healthz.py
COPY entrypoint.sh /data/entrypoint.sh
COPY nginx.conf /data/nginx.conf
RUN chmod +x /data/entrypoint.sh && \
    apt-get update && \
    apt-get install -y --no-install-recommends nginx && \
    rm -rf /var/lib/apt/lists/*

EXPOSE 80 8002 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://127.0.0.1:80/livez || exit 1

ENTRYPOINT ["/data/entrypoint.sh"]
