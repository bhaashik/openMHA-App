# QUICKSTART

This is the shortest path to running the current prototype.

## 1. Local Ubuntu Smoke Test

From the repository root:

```bash
./scripts/local-smoke-test.sh
```

Expected result:

- a processed WAV appears under `runtime/output/`;
- the JACK dummy profile starts;
- openMHA accepts a control command;
- the dummy profile stops cleanly.

## 2. Local Laptop Audible Test

Use this only from a normal terminal where ALSA sound devices are visible:

```bash
./scripts/laptop-safe-test.sh
```

In a second terminal, gently raise gain if you want to hear microphone loopback:

```bash
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains=[-45 -45]"
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains=[-40 -40]"
```

Return to safe gain:

```bash
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains=[-60 -60]"
```

For diagnostics:

```bash
./scripts/jack-diagnostics.sh ubuntu-hda-pch
./scripts/jack-output-tone.sh 5
```

## 3. Raspberry Pi Setup Summary

Use:

```text
Raspberry Pi OS Lite 64-bit
SSH enabled
WiFi configured if needed
No desktop required
```

Install baseline packages:

```bash
sudo apt update
sudo apt install -y git python3 alsa-utils jackd2 jack-tools netcat-openbsd build-essential octave libjack-jackd2-dev
```

Add the user to the audio group:

```bash
sudo usermod -aG audio "$USER"
```

Log out and back in, or reboot.

Clone this repository:

```bash
git clone https://github.com/bhaashik/openMHA-App.git
cd openMHA-App
```

Install or build openMHA so that `mha` is on `PATH`:

```bash
command -v mha
```

If that prints nothing, install openMHA from the available package/repository for your OS, or build the bundled `openMHA/` tree for the Pi before continuing.

Build helper tools from the reference prototype:

```bash
./scripts/build-helpers.sh
```

Check audio devices:

```bash
aplay -l
arecord -l
```

Adjust `profiles/raspberry-pi.env` if your ALSA card name is not `audioinjectorpi`.

Start:

```bash
./scripts/start-profile.sh raspberry-pi
./scripts/status.sh raspberry-pi
```

Stop:

```bash
./scripts/stop-profile.sh raspberry-pi
```

## 4. Start The Web Frontend

On the Pi:

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

From a laptop/phone on the same network:

```text
http://<raspberry-pi-ip>:8080
```

Use the UI in this order:

1. Press `Start`.
2. Confirm JACK/openMHA status.
3. Keep mode `Muted` until levels are safe.
4. Try `Identity` for basic loopback.
5. Try `Compression` after identity works.
6. Enter audiogram/test notes.
7. Press `Stop`.

## 5. Safety Checklist

Before putting headphones on:

- physical volume is low;
- output starts muted;
- JACK/openMHA status is visible;
- the correct sound card is selected;
- feedback path is controlled;
- a fast stop path is available.

Emergency stop:

```bash
./scripts/stop-profile.sh raspberry-pi
```

## 6. Read More

- [docs/raspberry-pi-setup.md](docs/raspberry-pi-setup.md)
- [docs/local-ubuntu-testing.md](docs/local-ubuntu-testing.md)
- [docs/device-setup-plan.md](docs/device-setup-plan.md)
- [docs/raspberry-pi-frontend-plan.md](docs/raspberry-pi-frontend-plan.md)
