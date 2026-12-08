#!/bin/sh
# Build-time only (called from Dockerfile): make queue "PDF" a raw queue on the pdfsave backend.
set -e

wait_cups() {
  i=0
  while ! lpstat -r 2>/dev/null | grep -q running; do
    i=$((i + 1)); [ $i -le 30 ] || { echo "cupsd did not start" >&2; exit 1; }
    sleep 1
  done
}

cupsd
wait_cups

lpadmin -p PDF -E -v pdfsave:/ -m raw
lpadmin -d PDF
# Upstream cupsd.conf already has this; kept so CUPS never advertises the queue itself
# (the image's static Avahi file does that). cupsctl restarts cupsd.
cupsctl BrowseLocalProtocols=none
sleep 2
wait_cups

i=0
until grep -q 'DeviceURI pdfsave:/' /etc/cups/printers.conf 2>/dev/null; do
  i=$((i + 1)); [ $i -le 30 ] || { echo "printers.conf not updated" >&2; exit 1; }
  sleep 1
done

kill -TERM "$(cat /var/run/cups/cupsd.pid 2>/dev/null)" 2>/dev/null || killall cupsd || true
sleep 2
lpstat -v 2>/dev/null || true
echo "Queue PDF -> pdfsave:/ (raw) configured."
