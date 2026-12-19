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

    # Account 1: DS_EMAIL / DS_PASSWORD / DS_DEVICE_ID
    # Extra accounts: DS_EMAIL_2 / DS_PASSWORD_2 / DS_DEVICE_ID_2, _3, _4, ...
    # The loop stops at the first missing numbered account (no gaps).
    n=1
    while [ "$n" -le 50 ]; do
        if [ "$n" -eq 1 ]; then
            e="${DS_EMAIL:-}"; p="${DS_PASSWORD:-}"; d="${DS_DEVICE_ID:-}"
            m="${DS_MOBILE:-}"; a="${DS_AREA_CODE:-}"
        else
            e="$(eval echo "\${DS_EMAIL_${n}:-}")"
            p="$(eval echo "\${DS_PASSWORD_${n}:-}")"
            d="$(eval echo "\${DS_DEVICE_ID_${n}:-}")"
            m="$(eval echo "\${DS_MOBILE_${n}:-}")"
            a="$(eval echo "\${DS_AREA_CODE_${n}:-}")"
        fi
        if [ -n "$e" ] && [ -n "$p" ]; then
            [ "$n" -eq 1 ] && echo '[ds_core]'
            echo '[[ds_core.accounts]]'
            echo "email = \"${e}\""
            echo "mobile = \"${m}\""
            echo "area_code = \"${a}\""
            echo "password = \"${p}\""
            echo "device_id = \"${d}\""
        elif [ "$n" -gt 1 ]; then
            break
        fi
        n=$((n + 1))
    done

    # Optional fuzzy tool-call tag aliases (comma-separated), e.g.
    # TOOL_CALL_EXTRA_STARTS="<|tool_calls_begin|>,<tool_calls_begin>"
    if [ -n "${TOOL_CALL_EXTRA_STARTS:-}" ]; then
        echo 'tool_call.extra_starts = ['"$(echo "$TOOL_CALL_EXTRA_STARTS" | sed 's/,/\", \"/g; s/^/"/; s/$/"/')"']'
    fi
    if [ -n "${TOOL_CALL_EXTRA_ENDS:-}" ]; then
        echo 'tool_call.extra_ends = ['"$(echo "$TOOL_CALL_EXTRA_ENDS" | sed 's/,/\", \"/g; s/^/"/; s/$/"/')"']'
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