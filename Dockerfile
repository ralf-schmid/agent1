FROM python:3.15-slim

# UTF-8 für Konsolenausgabe (sonst kaputte Emojis/Umlaute in Logs)
ENV LANG=C.UTF-8 \
    PYTHONIOENCODING=utf-8

# Arbeitsverzeichnis
WORKDIR /app

# System-Dependencies + alle Debian-Sicherheitsupdates einspielen, damit das
# Image nicht nur so aktuell ist wie das zuletzt gezogene Basis-Image.
RUN apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
    bash \
    && rm -rf /var/lib/apt/lists/*

# pip bringt ein eigenes certifi mit (pip/_vendor/certifi). Versionen bis
# 2026.10.18 enthalten kompromittierte emSign-Roots (CVE-2026-144304), daher
# pip und certifi auf gefixte Staende heben.
RUN pip install --no-cache-dir --upgrade "pip>=26.3" "certifi>=2026.10.19"

# Anwendungscode kopieren (für pip install benötigt)
COPY pyproject.toml README.md ./
COPY src/ ./src/

# Python Dependencies und Paket installieren. Danach pip selbst entfernen:
# zur Laufzeit unnoetig, und pip vendort ein altes setuptools (70.3.0,
# CVE-2025-47273), das Scanner (dtadmin/Trivy) sonst als HIGH melden.
RUN pip install --no-cache-dir . \
    && pip uninstall -y pip

# Daten-Verzeichnis kopieren
COPY data/ ./data/

# Entrypoint-Skript kopieren
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Sicherstellen, dass data-Verzeichnis existiert und schreibbar ist
# (wird ggf. durch Volume-Mount überschrieben)
RUN mkdir -p /app/data

# Healthcheck
HEALTHCHECK --interval=60s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import sys; sys.exit(0)"

# Einstiegspunkt - kann mit Argumenten überschrieben werden
# Standard: Scheduler-Modus
# --once: Einmaliger Post
# --dry-run: Vorschau ohne Post
# shell/bash: Startet eine Shell für Debugging
ENTRYPOINT ["docker-entrypoint.sh"]
CMD []
