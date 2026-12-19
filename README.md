# ds2api on Render (free tier)

Docker deployment of [ds2api](https://github.com/nvnhann/ds2api) (DeepSeek web →
OpenAI/Anthropic-compatible API proxy), packaged so it survives Render's
ephemeral filesystem: `config.toml` is regenerated from environment variables
on every container start.

## Environment variables

| Variable | Required | Notes |
|---|---|---|
| `DS_EMAIL` | yes | DeepSeek account email |
| `DS_PASSWORD` | yes | DeepSeek account password |
| `DS_DEVICE_ID` | yes | Device fingerprint captured from a real browser (see below). Login is rejected without it. |
| `API_KEYS` | no | Comma-separated API keys to pre-seed, e.g. `sk-mykey1,sk-mykey2` |
| `DS_EMAIL_2`, `DS_PASSWORD_2`, `DS_DEVICE_ID_2` | no | Second pool account; add `_3`, `_4`, … for more (no gaps — numbering stops at the first missing one). Each account **must** have its own `device_id` from a separate browser profile. |
| `CORS_ORIGINS` | no | Comma-separated allowed origins for browser clients |
| `RUST_LOG` | no | `info` default |

`PORT` is injected by Render; the entrypoint binds the server to it.

## Getting the `device_id`

1. Open `https://chat.deepseek.com/sign_in` in Chrome and log in once.
2. Open DevTools → Network, filter for `users/login`, trigger a login, and copy
   the `device_id` value from the request payload.
   (Or run `SMSdk.getDeviceId()` in the console once `SMSdk` is ready.)

## Deploy

Push this folder to a GitHub repo, then on Render: **New → Blueprint →** pick
the repo. Fill in the env var values when prompted. The service URL will be
`https://<name>.onrender.com`.

- Admin panel: `https://<name>.onrender.com/admin` (set a password on first visit)
- Health check: `https://<name>.onrender.com/health`
- API base for clients: `https://<name>.onrender.com/v1` (OpenAI-compatible) or
  `.../anthropic/v1` (Anthropic-compatible)

## Caveats of the free tier

- Service sleeps after 15 min without traffic; the next request takes ~30–60 s
  to wake it.
- Filesystem is ephemeral: anything changed via the admin panel (extra accounts,
  API keys, admin password) is lost on restart. Keep accounts and keys in the
  env vars above instead.
- 750 instance-hours/month = one service can run continuously.