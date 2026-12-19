FROM alpine:3.21
RUN apk add --no-cache ca-certificates

# Upstream v0.5.1 static musl binary (includes x-hif-leim risk-control tokens).
# The old ghcr.io/niyueee/ds-free-api:latest image is v0.2.6, which predates
# the 2026-09/10 upstream risk-control changes and gets accounts muted fast.
RUN wget -q -O /tmp/ds.tar.gz \
      "https://github.com/NIyueeE/ds-free-api/releases/download/v0.5.1/ds-free-api-v0.5.1-linux-x86_64-musl.tar.gz" \
    && mkdir -p /tmp/ds /app \
    && tar -xzf /tmp/ds.tar.gz -C /tmp/ds \
    && find /tmp/ds -type f -name "ds-free-api*" -exec mv {} /app/ds-free-api \; \
    && chmod +x /app/ds-free-api \
    && rm -rf /tmp/ds /tmp/ds.tar.gz

WORKDIR /app

COPY render-entrypoint.sh /app/render-entrypoint.sh
RUN chmod +x /app/render-entrypoint.sh

ENV RUST_LOG=info \
    DS_DATA_DIR=/app/data \
    DS_CONFIG_PATH=/app/config/config.toml

EXPOSE 22217

ENTRYPOINT ["/app/render-entrypoint.sh"]