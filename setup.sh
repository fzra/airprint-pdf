#!/bin/sh
# Rebuilds the running setup on ocr.dahlgrens.local exactly as it was done by hand
# on 2026-12-08 (from shell history). Run as a sudoer from this repo directory.
set -e
IMG=thyrlian/air-pdf-printer
docker pull $IMG
docker rm -f air-pdf-printer 2>/dev/null || true
docker run --network=host -d --name air-pdf-printer \
  -v /mnt/datalists:/var/spool/cups-pdf $IMG
sleep 5
# Custom backend: keep the original PDF instead of cups-pdf's re-rendered copy
docker cp pdfsave air-pdf-printer:/usr/lib/cups/backend/pdfsave
docker exec air-pdf-printer chown root:root /usr/lib/cups/backend/pdfsave
docker exec air-pdf-printer chmod 755 /usr/lib/cups/backend/pdfsave
docker exec air-pdf-printer lpadmin -p PDF -E -v pdfsave:/ -m raw
docker exec air-pdf-printer cupsctl BrowseLocalProtocols=none
# Freeze into a local image and run that with auto-restart
docker commit air-pdf-printer air-pdf-printer:pdfsave
docker rm -f air-pdf-printer
docker run --network=host -d --restart unless-stopped \
  -v /mnt/datalists:/var/spool/cups-pdf \
  --name air-pdf-printer air-pdf-printer:pdfsave
docker exec air-pdf-printer lpstat -v
