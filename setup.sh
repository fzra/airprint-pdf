#!/bin/sh
# Build and (re)start the AirPrint PDF printer on ocr.dahlgrens.local.
# Run from this repo directory as a sudoer:  sudo ./setup.sh
# Optional: sudo ADMIN_PASSWORD='...' ./setup.sh  (replaces the CUPS admin password)
set -e

IMAGE=air-pdf-printer:pdfsave
NAME=air-pdf-printer
SHARE=/mnt/datalists

# Refuse to start without the share, or PDFs would silently land on the VM's disk.
if ! mountpoint -q "$SHARE"; then
  echo "ERROR: $SHARE is not mounted (check /etc/fstab and the SMB credentials)." >&2
  exit 1
fi

docker build --pull --build-arg ADMIN_PASSWORD="${ADMIN_PASSWORD:-}" -t "$IMAGE" .

docker rm -f "$NAME" 2>/dev/null || true
docker run --network=host -d --restart unless-stopped \
  -v "$SHARE":/var/spool/cups-pdf \
  --name "$NAME" "$IMAGE"

# Wait for CUPS inside the container, then show the queue
i=0
until docker exec "$NAME" lpstat -r 2>/dev/null | grep -q running; do
  i=$((i + 1)); [ $i -le 30 ] || { echo "ERROR: CUPS did not start" >&2; exit 1; }
  sleep 1
done
docker exec "$NAME" lpstat -v
