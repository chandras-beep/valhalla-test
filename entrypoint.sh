#!/bin/sh
set -e
valhalla_service /data/valhalla.json 1 &
python3 /data/healthz.py &
exec nginx -c /data/nginx.conf -g "daemon off;"
