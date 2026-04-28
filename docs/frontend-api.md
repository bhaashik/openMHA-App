# Frontend API

The frontend server is implemented in `web/server.py` using only the Python standard library. It serves static files from `web/static/` and exposes a small allow-listed HTTP API for prototype control.

Start:

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

Default local URL:

```text
http://127.0.0.1:8080
```

## Security Model

This server is for trusted local prototype networks only.

It deliberately does not expose:

- arbitrary shell commands;
- arbitrary openMHA TCP commands;
- user authentication;
- HTTPS;
- internet-facing hardening.

Do not expose it directly to the public internet.

## Profile Parameter

Most endpoints use the `raspberry-pi` profile by default. A different profile may be provided as a query parameter or JSON body field:

```text
profile=raspberry-pi
```

Profile names are restricted to simple filename-safe characters and must match a file in `profiles/`.

## Endpoints

### `GET /api/status`

Returns wrapper status by calling:

```bash
./scripts/status.sh <profile>
```

Example:

```bash
curl "http://127.0.0.1:8080/api/status?profile=raspberry-pi"
```

Response shape:

```json
{
  "ok": true,
  "raw": {
    "ok": true,
    "code": 0,
    "stdout": "profile=raspberry-pi\n...",
    "stderr": ""
  },
  "status": {
    "profile": "raspberry-pi",
    "backend": "jack-alsa",
    "jack": "running pid=1234",
    "mha": "running pid=1235"
  }
}
```

### `POST /api/start`

Starts the selected profile:

```bash
./scripts/start-profile.sh <profile>
```

Example:

```bash
curl -X POST "http://127.0.0.1:8080/api/start" \
  -H "content-type: application/json" \
  -d '{"profile":"raspberry-pi"}'
```

### `POST /api/stop`

Stops the selected profile:

```bash
./scripts/stop-profile.sh <profile>
```

Example:

```bash
curl -X POST "http://127.0.0.1:8080/api/stop" \
  -H "content-type: application/json" \
  -d '{"profile":"raspberry-pi"}'
```

### `POST /api/restart`

Stops and starts the selected profile.

Example:

```bash
curl -X POST "http://127.0.0.1:8080/api/restart" \
  -H "content-type: application/json" \
  -d '{"profile":"raspberry-pi"}'
```

### `POST /api/mode`

Switches the openMHA processing mode through an allow-listed command.

Supported modes:

| Mode | openMHA command |
| --- | --- |
| `muted` | `mha.transducers.mhachain.altplugs.select = (none)` |
| `compression` | `mha.transducers.mhachain.altplugs.select = dynamiccompression` |
| `identity` | `mha.transducers.mhachain.altplugs.select = identity` |

Example:

```bash
curl -X POST "http://127.0.0.1:8080/api/mode" \
  -H "content-type: application/json" \
  -d '{"profile":"raspberry-pi","mode":"identity"}'
```

### `GET /api/query?name=mode`

Queries the current openMHA mode:

```bash
./scripts/send-command.sh <profile> "mha.transducers.mhachain.altplugs.select?val"
```

Example:

```bash
curl "http://127.0.0.1:8080/api/query?profile=raspberry-pi&name=mode"
```

Supported query names:

| Name | openMHA command |
| --- | --- |
| `mode` | `mha.transducers.mhachain.altplugs.select?val` |
| `gain_table` | `mha.transducers.mhachain.altplugs.dynamiccompression.mhachain.dc.gtdata?val` |

### `GET /api/audiogram`

Returns the last saved audiogram from:

```text
runtime/state/audiogram-latest.json
```

Example:

```bash
curl "http://127.0.0.1:8080/api/audiogram"
```

### `POST /api/audiogram`

Saves audiogram data and notes to:

```text
runtime/state/audiogram-latest.json
```

Frequencies:

```text
250, 500, 1000, 2000, 4000, 8000 Hz
```

Allowed threshold range:

```text
-10 to 120 dB
```

Example:

```bash
curl -X POST "http://127.0.0.1:8080/api/audiogram" \
  -H "content-type: application/json" \
  -d '{
    "ears": {
      "left": {"250": 20, "500": 25, "1000": 30},
      "right": {"250": 15, "500": 20, "1000": 25}
    },
    "notes": "first fitting test"
  }'
```

## Runtime State

The frontend may write:

```text
runtime/state/audiogram-latest.json
runtime/state/frontend-state.json
```

The `runtime/` directory is ignored by git.

## Next API Additions

Planned:

- `POST /api/apply-audiogram`: generate and upload an openMHA gain table.
- `POST /api/record/start` and `POST /api/record/stop`.
- `POST /api/hearing-test/tone`: calibrated safe stimulus.
- `GET /api/logs`: recent JACK/openMHA logs and xrun summary.
