# airprint-pdf

AirPrint "PDF" printer on `ocr.dahlgrens.local`: iPhones/iPads print to it and the original PDF lands on `\\DG-SERVER18\Gemensam\AirPDFPrint\original\`.

## How it runs

- Docker container `air-pdf-printer`, image `air-pdf-printer:pdfsave` (local commit of [`thyrlian/air-pdf-printer`](https://hub.docker.com/r/thyrlian/air-pdf-printer) with the changes below), `--network=host`, `--restart unless-stopped`.
- Volume: host `/mnt/datalists` → container `/var/spool/cups-pdf`.
- `/mnt/datalists` is `//DG-SERVER18/Gemensam/AirPDFPrint`, mounted from `/etc/fstab`:
  ```
  //DG-SERVER18/Gemensam/AirPDFPrint  /mnt/datalists  cifs  credentials=/root/.smb-datalists,vers=3.0,_netdev,nofail,uid=0,gid=0,file_mode=0666,dir_mode=0777  0  0
  ```
  (credentials file stays on the server)

## Changes on top of the base image

- `pdfsave`: CUPS backend that saves the job file as received, named `YYYYMMDD-HHMMSS_job<id>_<title>.pdf`, into `original/`.
- Queue `PDF` → `pdfsave:/`, raw (no filtering).
- `cupsctl BrowseLocalProtocols=none` (CUPS itself doesn't advertise; the image's Avahi AirPrint service does).

## Rebuild

`sudo ./setup.sh` replays the manual steps from 2026-12-08. The committed image is not reproducible from a Dockerfile yet.
