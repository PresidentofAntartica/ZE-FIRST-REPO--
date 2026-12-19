#!/bin/sh
# Regenerate config.toml from environment variables on every start.
# Needed because Render free tier has an ephemeral filesystem: any config
# written at runtime (admin panel changes) is lost on restart, so the
# durable source of truth is the env vars configured in the dashboard.
set -eu

CONFIG="/app/config/config.toml"
PORT="${PORT:-22217}"

mkdir -p /app/config /app/data

{
    echo '[server]'
    echo 'host = "0.0.0.0"'
    echo "port = ${PORT}"

    if [ -n "${CORS_ORIGINS:-}" ]; then
        echo "cors_origins = [$(echo "$CORS_ORIGINS" | sed 's/,/\", \"/g; s/^/"/; s/$/"/')]"
    fi

    # Optional pre-seeded API keys (comma-separated)
    if [ -n "${API_KEYS:-}" ]; then
        OLD_IFS="$IFS"; IFS=','
        for k in $API_KEYS; do
            echo '[[api_keys]]'
            echo "key = \"$(echo "$k" | sed 's/^ *//; s/ *$//')\""
            echo 'description = "seeded from env"'
        done
        IFS="$OLD_IFS"
    fi

    if [ -n "${DS_EMAIL:-}" ] && [ -n "${DS_PASSWORD:-}" ]; then
        echo '[[ds_core.accounts]]'
        echo "email = \"${DS_EMAIL}\""
        echo "mobile = \"${DS_MOBILE:-}\""
        echo "area_code = \"${DS_AREA_CODE:-}\""
        echo "password = \"${DS_PASSWORD}\""
        echo "device_id = \"${DS_DEVICE_ID:-}\""
    fi
} > "$CONFIG"
chmod 600 "$CONFIG"

if [ -z "${DS_EMAIL:-}" ]; then
    echo "[render-entrypoint] WARNING: DS_EMAIL not set — no account configured. Add an account via /admin or set env vars." >&2
elif [ -z "${DS_DEVICE_ID:-}" ]; then
    echo "[render-entrypoint] WARNING: DS_DEVICE_ID not set — DeepSeek risk control will reject login (RISK_DEVICE_DETECTED)." >&2
fi

if [ -x /app/entrypoint.sh ]; then
    exec /app/entrypoint.sh
fi
exec /app/ds-free-api