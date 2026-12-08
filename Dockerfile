# AirPrint "PDF" printer that saves the original PDF as sent by iOS.
# Base: thyrlian/air-pdf-printer (Alpine, CUPS + Avahi AirPrint advertising).
FROM thyrlian/air-pdf-printer:latest

# Backend must be owned by root and not group/world-writable, or CUPS refuses to run it.
COPY pdfsave /usr/lib/cups/backend/pdfsave
RUN chown root:root /usr/lib/cups/backend/pdfsave \
 && chmod 0755 /usr/lib/cups/backend/pdfsave

# Re-point the image's "PDF" queue at pdfsave as a raw queue (no PDF->PS->PDF round trip).
# Same pattern as upstream scripts/config.sh: start cupsd, configure, wait for the config
# to be written, stop cupsd. Upstream start.sh does not recreate the queue at runtime.
COPY configure-queue.sh /tmp/configure-queue.sh
RUN sh /tmp/configure-queue.sh && rm /tmp/configure-queue.sh

# Optional: replace the base image's default CUPS admin password ("printer").
# docker build --build-arg ADMIN_PASSWORD=... (setup.sh passes $ADMIN_PASSWORD if set)
ARG ADMIN_PASSWORD=
RUN if [ -n "$ADMIN_PASSWORD" ]; then \
      printf '%s\n%s\n' "$ADMIN_PASSWORD" "$ADMIN_PASSWORD" | passwd root >/dev/null; \
    fi
