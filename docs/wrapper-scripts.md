# Wrapper Scripts And Profiles

This project uses a shell-first wrapper around openMHA. The scripts are intentionally small so hardware bring-up remains easy to debug.

## Profiles

Profiles live in `profiles/*.env`.

Current profiles:

| Profile | Purpose |
| --- | --- |
| `ubuntu-file` | Local file-based openMHA smoke test |
| `ubuntu-jack-dummy` | Local JACK dummy backend control test |
| `ubuntu-hda-pch` | Ubuntu laptop HDA Intel PCH audible test |
| `raspberry-pi` | Raspberry Pi Audio Injector style profile |
| `beaglebone-cape4all` | BeagleBone/Cape4all planning profile |

Profile fields:

| Field | Meaning |
| --- | --- |
| `PROFILE_NAME` | Human/script profile name |
| `BACKEND` | Wrapper backend: `file`, `jack-dummy`, `jack-alsa`, or `alsa` |
| `MHA_HOST` | openMHA TCP host |
| `MHA_PORT` | openMHA TCP port |
| `MHA_CONFIG` | openMHA config file to read |
| `MHA_LOG` | openMHA log path |
| `JACK_LOG` | JACK log path |
| `SOUND_DEVICE` | ALSA card name or number |
| `SOUND_STREAM` | ALSA device number |
| `SAMPLE_RATE` | JACK/openMHA sample rate |
| `FRAGMENT_SIZE` | JACK period size/openMHA fragment size expectation |
| `PERIODS` | JACK periods/buffer count |
| `JACK_DRIVER` | JACK backend driver |
| `JACK_REALTIME` | `yes` or `no`; used by some profiles |
| `JACK_EXTRA_ARGS` | Additional JACK startup arguments |

## Runtime Directory

Generated files live under `runtime/`:

```text
runtime/logs/      JACK and openMHA logs
runtime/pids/      process id files
runtime/output/    generated WAV/output files
runtime/state/     frontend state and audiogram JSON
```

`runtime/` is ignored by git.

## Script Reference

### `scripts/start-profile.sh`

Starts a profile.

```bash
./scripts/start-profile.sh <profile>
```

Examples:

```bash
./scripts/start-profile.sh ubuntu-jack-dummy
./scripts/start-profile.sh raspberry-pi
```

For service use, the script also accepts:

```bash
./scripts/start-profile.sh <profile> --foreground
```

Current backends:

- `file`: run openMHA file processing and exit.
- `jack-dummy`: start JACK dummy and openMHA.
- `jack-alsa`: start JACK with an ALSA hardware device and openMHA.
- `alsa`: start openMHA config that manages ALSA directly.

### `scripts/stop-profile.sh`

Stops wrapper-managed openMHA and JACK processes for a profile.

```bash
./scripts/stop-profile.sh <profile>
```

Example:

```bash
./scripts/stop-profile.sh raspberry-pi
```

### `scripts/status.sh`

Prints profile/backend/config and process status.

```bash
./scripts/status.sh <profile>
```

Example output:

```text
profile=raspberry-pi
backend=jack-alsa
config=hearingaid-prototype/openMHA.cfg
jack=running pid=1234
mha=running pid=1235
```

### `scripts/send-command.sh`

Sends one openMHA TCP command to the configured profile host/port.

```bash
./scripts/send-command.sh <profile> "<openMHA-command>"
```

Examples:

```bash
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select?val"
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = identity"
```

Use this carefully. The web frontend exposes only allow-listed commands for safety.

### `scripts/local-smoke-test.sh`

Runs local non-hardware smoke checks.

```bash
./scripts/local-smoke-test.sh
```

Expected:

- file profile produces a WAV output;
- dummy JACK profile starts;
- openMHA accepts a gain query/change;
- dummy profile stops.

### `scripts/laptop-safe-test.sh`

Runs the Ubuntu laptop HDA profile at safe muted gain and prints gentle gain commands.

```bash
./scripts/laptop-safe-test.sh
```

Use from a normal terminal where ALSA devices are visible.

### `scripts/jack-diagnostics.sh`

Prints wrapper status, JACK ports/connections, openMHA gain query, and recent logs.

```bash
./scripts/jack-diagnostics.sh <profile>
```

Examples:

```bash
./scripts/jack-diagnostics.sh ubuntu-hda-pch
./scripts/jack-diagnostics.sh raspberry-pi
```

### `scripts/jack-output-tone.sh`

Starts a short JACK metronome/click test.

```bash
./scripts/jack-output-tone.sh 5
```

Use it to confirm JACK playback reaches headphones independently of openMHA.

### `scripts/build-helpers.sh`

Builds helper binaries in the bundled `hearingaid-prototype` tree.

```bash
./scripts/build-helpers.sh
```

Requires compiler and JACK development headers.

### `scripts/start-frontend.sh`

Starts the Python web frontend/API server.

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

Open:

```text
http://<device-ip>:8080
```

## Common Raspberry Pi Commands

```bash
./scripts/build-helpers.sh
./scripts/start-profile.sh raspberry-pi
./scripts/status.sh raspberry-pi
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = (none)"
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = identity"
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = dynamiccompression"
./scripts/stop-profile.sh raspberry-pi
```

## Troubleshooting

If a profile says it is already running:

```bash
./scripts/status.sh <profile>
./scripts/stop-profile.sh <profile>
```

If JACK fails:

```bash
tail -80 runtime/logs/<profile>-jack.log
```

If openMHA fails:

```bash
tail -80 runtime/logs/<profile>-mha.stdout.log
tail -80 runtime/logs/<profile>-mha.log
```

If audio devices are missing:

```bash
aplay -l
arecord -l
groups
```

Confirm the user is in the `audio` group and the profile `SOUND_DEVICE` matches the target card.
