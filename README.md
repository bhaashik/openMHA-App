# openMHA-App

Wrapper application and prototype control surface for building an affordable hearing-aid research prototype around [openMHA](https://www.openmha.org/).

The project currently targets small Linux boards first:

- Raspberry Pi for the first usable prototype.
- BeagleBone/Cape4all or another multichannel audio interface for later research-grade multichannel testing.
- Android/smartphone support as a separate later sub-project.

The wrapper does not reimplement hearing-aid DSP. It starts, stops, configures, and controls openMHA profiles safely so that hardware bring-up, manual listening tests, audiogram-based fitting, and later frontend work can be repeated reliably.

## Current State

Implemented:

- Shell profile runner for openMHA and JACK/ALSA-backed profiles.
- Local Ubuntu profiles for file, dummy JACK, and laptop HDA testing.
- Raspberry Pi profile based on the bundled `hearingaid-prototype` openMHA config.
- BeagleBone placeholder profile/config.
- Dependency-free Python web frontend scaffold.
- Browser UI for start/stop/restart, runtime status, mode switching, and audiogram entry.
- Documentation for local Ubuntu testing, device setup, Raspberry Pi frontend, smartphone feasibility, and hardware positioning.

Validated locally on Ubuntu 24.04:

- openMHA can be started/stopped by wrapper scripts.
- Laptop HDA Intel PCH profile can route microphone input through openMHA to headphones.
- JACK/openMHA control commands work.
- Frontend API status and audiogram endpoints work.

## Repository Layout

```text
configs/                 openMHA config files for wrapper-managed profiles
docs/                    project documentation and setup plans
hearingaid-prototype/    cloned/reference Raspberry Pi hearing-aid prototype
openMHA/                 cloned/reference openMHA source tree
profiles/                hardware/runtime profile environment files
references/              papers/manuals/reference material
runtime/                 generated logs, pids, output files, and state; ignored by git
scripts/                 wrapper scripts and diagnostics
systemd/                 service templates
web/                     dependency-free web frontend and API server
```

## Hardware Strategy

### Raspberry Pi

Raspberry Pi is the first user-facing validation target. It is best for:

- proving the wrapper workflow;
- validating the browser UI;
- testing safe live audio startup;
- running stereo identity/compression modes;
- entering audiograms and later uploading gain tables;
- collecting manual listening feedback.

Recommended OS: **Raspberry Pi OS Lite 64-bit**.

### BeagleBone

BeagleBone is only clearly better if paired with a suitable multichannel audio interface. Cape4all is the best-known openMHA research path, but if it is unavailable, BeagleBone alone is not automatically better than Raspberry Pi.

Use BeagleBone later if we can source:

- minimum 4 input / 2 output channels;
- better 4 input / 4 output;
- ideal 6 input / 4 output or more;
- ALSA-visible capture/playback;
- stable 48 kHz operation.

Without Cape4all, a good Raspberry Pi plus a class-compliant multichannel USB audio interface may be more practical.

### Smartphone

Smartphone support is plausible but separate. The practical near-term phone path is remote control of the Raspberry Pi frontend. True on-phone processing needs a native Android audio backend using Oboe/AAudio and a statically linked subset of openMHA.

## Safety Notice

This is a prototype/research wrapper, not a certified medical device.

Use conservative output levels. Start muted. Use headphones at low volume during bring-up. Do not reuse calibration values across different microphones, receivers, sound cards, amplifiers, or earphones. Real hearing-aid use requires proper calibration, output limiting, and domain expertise.

## Quick Start

See [QUICKSTART.md](QUICKSTART.md).

For Raspberry Pi setup, see [docs/raspberry-pi-setup.md](docs/raspberry-pi-setup.md).

## Common Commands

Run the local smoke test:

```bash
./scripts/local-smoke-test.sh
```

Start the local laptop profile:

```bash
./scripts/start-profile.sh ubuntu-hda-pch
./scripts/status.sh ubuntu-hda-pch
./scripts/stop-profile.sh ubuntu-hda-pch
```

Start the Raspberry Pi profile:

```bash
./scripts/build-helpers.sh
./scripts/start-profile.sh raspberry-pi
./scripts/status.sh raspberry-pi
./scripts/stop-profile.sh raspberry-pi
```

Start the web frontend:

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

Open:

```text
http://<device-ip>:8080
```

## Documentation Index

- [QUICKSTART.md](QUICKSTART.md): shortest path to running the prototype.
- [docs/local-ubuntu-testing.md](docs/local-ubuntu-testing.md): local Ubuntu 24.04 testing flow.
- [docs/raspberry-pi-setup.md](docs/raspberry-pi-setup.md): Raspberry Pi OS setup and first audio test.
- [docs/raspberry-pi-frontend-plan.md](docs/raspberry-pi-frontend-plan.md): frontend/API scope and next controls.
- [docs/frontend-api.md](docs/frontend-api.md): current frontend HTTP API.
- [docs/wrapper-scripts.md](docs/wrapper-scripts.md): scripts, profiles, runtime files, and diagnostics.
- [docs/device-setup-plan.md](docs/device-setup-plan.md): full device setup strategy.
- [docs/hardware-selection.md](docs/hardware-selection.md): Raspberry Pi vs BeagleBone vs smartphone hardware notes.
- [docs/smartphone-feasibility.md](docs/smartphone-feasibility.md): Android/smartphone feasibility analysis.

## Current Limitations

- Raspberry Pi profile assumes an `audioinjectorpi`-style ALSA device name until adjusted for the actual card.
- The web frontend is intended for a trusted local network only.
- Audiogram values are saved but not yet converted into an uploaded openMHA gain table.
- Hearing-test stimulus controls are not yet wired into the frontend.
- Calibration workflow is documented but not automated.
- BeagleBone support is planning-level unless a suitable multichannel interface is available.

## License

This repository contains wrapper code and bundled/reference upstream projects. Check the license files in the repository root and in the bundled `openMHA/` and `hearingaid-prototype/` directories before redistribution.
