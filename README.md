# airprint-pdf

AirPrint "PDF" printer on `ocr.dahlgrens.local`: iPhones/iPads print to it and the PDF the device sends is saved unchanged (text layer intact, no re-rendering) to `\\DG-SERVER18\Gemensam\AirPDFPrint\original\`.

Built for exporting wiTECH data lists from the diagnosis iPad, which has no other export.

## How it runs

- Docker container `air-pdf-printer`, image `air-pdf-printer:pdfsave` built from this repo's `Dockerfile` on top of [`thyrlian/air-pdf-printer`](https://github.com/thyrlian/AirPdfPrinter) (Alpine, CUPS, Avahi AirPrint advertising).
- `--network=host` (needed for Bonjour/mDNS; Linux host only), `--restart unless-stopped`.
- Volume: host `/mnt/datalists` → container `/var/spool/cups-pdf`.
- `/mnt/datalists` is `//DG-SERVER18/Gemensam/AirPDFPrint`, mounted from `/etc/fstab`:
  ```
  //DG-SERVER18/Gemensam/AirPDFPrint  /mnt/datalists  cifs  credentials=/root/.smb-datalists,vers=3.0,_netdev,nofail,uid=0,gid=0,file_mode=0666,dir_mode=0777  0  0
  ```
  (credentials file stays on the server, not in this repo)

## Changes on top of the base image

- `pdfsave`: CUPS backend that writes the job file as received to `original/YYYYMMDD-HHMMSS_job<id>_<title>.<ext>`.
  - Timestamp is container time = **UTC**.
  - `<title>` is the job name from iOS with `%20` decoded and other characters replaced by `_` (wiTECH data lists come out as `<VIN>_ECM_Data_List`).
  - Extension follows CUPS `CONTENT_TYPE`: `.pdf` normally; `.urf`/`.ps`/`.jpg`/`.png`/`.bin` if the device ever sends something else.
  - Exits 1 if the file can't be written, so the job shows as failed in CUPS instead of disappearing.
  - Must be owned by root and mode 0755, or CUPS refuses to run it (`insecure permissions`).
- Queue `PDF` → `pdfsave:/`, raw (no filtering). Without this the base image converts PDF → PostScript → PDF via cups-pdf, which rasterises page 1 and scrambles the fonts.
- `BrowseLocalProtocols none`: CUPS doesn't advertise the queue itself; the image's static Avahi file (`/etc/avahi/services/AirPrint-PDF.service`) does. Otherwise iOS shows the printer twice.

## Build / rebuild

```
sudo ./setup.sh
```
Checks that `/mnt/datalists` is mounted, builds the image (pulling the latest base), recreates the container and prints the queue.

## Troubleshooting

```
sudo docker exec air-pdf-printer lpstat -t                 # queue state
sudo docker exec air-pdf-printer lpstat -W completed -o    # did jobs arrive
sudo docker exec air-pdf-printer tail -n 40 /var/log/cups/error_log
```

## Security notes

- The CUPS web UI listens on port 631 with admin user `root`, password `printer` (upstream default) unless you build with `sudo ADMIN_PASSWORD='...' ./setup.sh`. LAN-only either way.
- Host is Ubuntu 18.04 (out of standard support). Keep it off the internet.
