# Raspberry Pi Frontend Plan

## Goal

Provide a browser-based control surface for the Raspberry Pi prototype while keeping openMHA as the DSP runtime. The first UI should make manual testing safer and repeatable, not hide calibration or clinical decisions.

## Current Frontend Scaffold

The initial scaffold is dependency-free and runs with Python 3:

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

Then open:

```text
http://<raspberry-pi-ip>:8080
```

The server exposes only allow-listed operations:

- `GET /api/status`
- `POST /api/start`
- `POST /api/stop`
- `POST /api/restart`
- `POST /api/mode`
- `GET /api/query?name=mode`
- `GET /api/audiogram`
- `POST /api/audiogram`

It stores prototype state under `runtime/state/`.

## First UI Scope

The current browser UI covers:

- Raspberry Pi profile startup and shutdown.
- Runtime status for JACK and openMHA.
- Safe mode switching: muted, dynamic compression, identity.
- Audiogram entry for left/right thresholds at 250, 500, 1000, 2000, 4000, and 8000 Hz.
- Notes for calibration state, headset, sound card, and listening observations.

The audiogram is saved but not yet converted into an uploaded gain table. That is deliberate: we should validate the Pi audio path and calibration first, then connect the existing `hearingaid-prototype/tools/prescription_minimalistic.m` and `writegaintable.m` flow.

## Frontend Control Map

| UI Control | openMHA/prototype action | Status |
| --- | --- | --- |
| Start | `scripts/start-profile.sh raspberry-pi` | Wired |
| Stop | `scripts/stop-profile.sh raspberry-pi` | Wired |
| Restart | stop then start | Wired |
| Muted | `mha.transducers.mhachain.altplugs.select = (none)` | Wired |
| Compression | `mha.transducers.mhachain.altplugs.select = dynamiccompression` | Wired |
| Identity | `mha.transducers.mhachain.altplugs.select = identity` | Wired |
| Audiogram save | write JSON to `runtime/state/audiogram-latest.json` | Wired |
| Audiogram apply | generate/upload compression gain table | Pending |
| Hearing test tone | safe tone/noise presentation | Pending |
| Recording | openMHA `wavrec` command path | Pending |
| Session log | status, notes, config hash, xrun summary | Pending |

## RPi Bring-Up Sequence With Frontend

1. Boot Raspberry Pi with the selected sound card attached.
2. Confirm ALSA sees the card:

```bash
aplay -l
arecord -l
```

3. Start the frontend locally:

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

4. Open the UI from a laptop or phone on the same network.
5. Press `Start`.
6. Confirm status shows JACK and openMHA running.
7. Keep the system muted until headphone routing and physical volume are safe.
8. Switch to `Identity` first for basic loopback.
9. Switch to `Compression` only after identity is stable.
10. Enter audiogram/test notes for the session.
11. Stop from the UI after testing.

## Safety Defaults

- UI exposes `Muted` as the first listening mode.
- The server does not accept arbitrary shell commands.
- The server does not expose arbitrary openMHA commands.
- Audiogram values are range-checked between `-10` and `120` dB.
- The web server should run only on a trusted local network during prototype testing.

## Next Implementation Steps

1. Add a backend action to generate a gain table from the saved audiogram using the existing Octave functions.
2. Add an `Apply Audiogram` button that uploads the generated table through openMHA TCP control.
3. Add safe hearing-test stimulus controls with hard output limits and calibration warnings.
4. Add recording controls and per-session metadata.
5. Add xrun/log summaries to the status panel.
6. Package the frontend as a systemd service after manual Pi testing passes.

## Later Feature Tracks

- AI-assisted perception and noise handling should be added as optional processing modules after baseline compression and calibration are stable.
- Bluetooth streaming should be treated separately from the low-latency hearing-aid path, because Bluetooth routing and latency can undermine real-time use.
- Smartphone support should first be a remote-control app for this Pi service, then later a standalone Android native audio project if required.
