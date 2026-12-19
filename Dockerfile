FROM ghcr.io/niyueee/ds-free-api:latest

USER root
COPY render-entrypoint.sh /app/render-entrypoint.sh
RUN chmod +x /app/render-entrypoint.sh

ENV RUST_LOG=info \
    DS_DATA_DIR=/app/data \
    DS_CONFIG_PATH=/app/config/config.toml

EXPOSE 22217

ENTRYPOINT ["/app/render-entrypoint.sh"]