# Raspberry Pi Setup

## Recommended OS

Use **Raspberry Pi OS Lite 64-bit** for the first prototype.

Reasons:

- best default support for Raspberry Pi boot, overlays, and common audio HATs;
- simpler headless setup;
- fewer desktop audio services competing for ALSA devices;
- easier low-level ALSA/JACK debugging than a full desktop image.

Ubuntu can be tested later as a second profile if needed. Avoid Ubuntu Core for this phase because audio debugging and service customization are more constrained.

## Hardware

Minimum bring-up hardware:

- Raspberry Pi 3 or newer; Raspberry Pi 4/5 preferred.
- microSD card with Raspberry Pi OS Lite 64-bit.
- Power supply appropriate for the board.
- Network access over Ethernet or WiFi.
- Headphones or earphones for safe monitoring.
- Microphone/input path supported by the chosen audio interface.

Preferred audio hardware:

- I2S audio HAT with ALSA support, or
- class-compliant USB audio interface with capture and playback.

The current `raspberry-pi` profile assumes an Audio Injector style ALSA device:

```text
SOUND_DEVICE=audioinjectorpi
SOUND_STREAM=0
SAMPLE_RATE=48000
FRAGMENT_SIZE=48
PERIODS=2
```

If your card appears differently in `aplay -l`, update `profiles/raspberry-pi.env`.

## Flash OS

Using Raspberry Pi Imager:

1. Select Raspberry Pi OS Lite 64-bit.
2. Enable SSH.
3. Configure WiFi if not using Ethernet.
4. Set username/password.
5. Write image and boot the Pi.

Find the Pi:

```bash
ssh <user>@<raspberry-pi-ip>
```

## Install Packages

On the Pi:

```bash
sudo apt update
sudo apt install -y git python3 alsa-utils jackd2 jack-tools netcat-openbsd build-essential octave libjack-jackd2-dev
```

During JACK package installation, if asked whether to enable realtime priority, choose yes.

Add the user to the `audio` group:

```bash
sudo usermod -aG audio "$USER"
```

Reboot:

```bash
sudo reboot
```

After reconnecting, verify:

```bash
groups
```

The output should include `audio`.

## Realtime Limits

If JACK reports realtime permission errors, add an audio limits file:

```bash
sudo tee /etc/security/limits.d/audio.conf >/dev/null <<'EOF'
@audio   -  rtprio     95
@audio   -  memlock    unlimited
@audio   -  nice      -19
EOF
```

Log out and back in, or reboot.

## Get The Project

```bash
git clone https://github.com/bhaashik/openMHA-App.git
cd openMHA-App
```

If the repository already exists:

```bash
cd openMHA-App
git pull
```

## Install Or Build openMHA

The wrapper expects the `mha` command to be available:

```bash
command -v mha
```

If available, continue.

If not available, install openMHA from the appropriate package/repository for your OS, or build the bundled `openMHA/` source tree on the Pi. Keep the wrapper contract simple: `mha` must be on `PATH` before starting a profile.

Verify:

```bash
mha --help | head
```

## Build Prototype Helpers

The bundled `hearingaid-prototype` contains JACK helper clients for threshold noise and feedback experiments. Build them before full Pi testing:

```bash
./scripts/build-helpers.sh
```

If this fails, install missing compiler/JACK development packages and retry.

## Confirm Audio Device

List playback devices:

```bash
aplay -l
```

List capture devices:

```bash
arecord -l
```

If the card name is not `audioinjectorpi`, edit `profiles/raspberry-pi.env`.

Examples:

```bash
SOUND_DEVICE=audioinjectorpi
SOUND_STREAM=0
```

or for a numbered ALSA card:

```bash
SOUND_DEVICE=0
SOUND_STREAM=0
```

## First Start

Start the profile:

```bash
./scripts/start-profile.sh raspberry-pi
```

Check status:

```bash
./scripts/status.sh raspberry-pi
```

Expected:

```text
profile=raspberry-pi
backend=jack-alsa
jack=running ...
mha=running ...
```

Query openMHA mode:

```bash
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select?val"
```

Set safe muted mode:

```bash
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = (none)"
```

Try identity only after volume/routing is safe:

```bash
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = identity"
```

Try compression after identity works:

```bash
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select = dynamiccompression"
```

Stop:

```bash
./scripts/stop-profile.sh raspberry-pi
```

## Start The Web Frontend

Start from the Pi:

```bash
./scripts/start-frontend.sh --host 0.0.0.0 --port 8080
```

Open from another device on the same network:

```text
http://<raspberry-pi-ip>:8080
```

The current frontend provides:

- start/stop/restart;
- runtime status;
- muted/compression/identity mode switching;
- audiogram entry;
- test notes.

It intentionally does not yet upload audiogram-derived gain tables. That is the next planned integration step.

## Diagnostics

JACK/openMHA status:

```bash
./scripts/status.sh raspberry-pi
```

Detailed JACK routing and logs:

```bash
./scripts/jack-diagnostics.sh raspberry-pi
```

Recent logs:

```bash
tail -80 runtime/logs/raspberry-pi-jack.log
tail -80 runtime/logs/raspberry-pi-mha.stdout.log
```

If JACK cannot open the device:

- confirm `aplay -l` and `arecord -l`;
- confirm the profile `SOUND_DEVICE`;
- stop other audio services using the device;
- increase `FRAGMENT_SIZE` from `48` to `128` or `256` for first testing.

If audio glitches:

- start with larger buffers;
- confirm realtime permissions;
- reduce CPU load;
- use a better power supply;
- prefer wired headphones for testing.

## Conservative Buffer Tuning

The reference profile uses:

```text
FRAGMENT_SIZE=48
PERIODS=2
SAMPLE_RATE=48000
```

If unstable, start with:

```text
FRAGMENT_SIZE=128
PERIODS=2
```

or:

```text
FRAGMENT_SIZE=256
PERIODS=2
```

Reduce only after the profile runs without xruns/dropouts.

## Optional systemd Service

The repo includes a service template at `systemd/openmha-wrapper@.service`.

It assumes the project is installed at:

```text
/opt/openMHA-App
```

Install later, after manual testing is stable:

```bash
sudo mkdir -p /opt
sudo cp -a "$PWD" /opt/openMHA-App
sudo cp systemd/openmha-wrapper@.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable openmha-wrapper@raspberry-pi
sudo systemctl start openmha-wrapper@raspberry-pi
```

For now, prefer manual script startup while tuning hardware.

## Manual Test Checklist

1. Pi boots and SSH works.
2. ALSA sees playback and capture.
3. `mha` exists on `PATH`.
4. Helper tools build.
5. `start-profile.sh raspberry-pi` starts JACK and openMHA.
6. Status reports both running.
7. Muted mode is selected.
8. Identity mode produces safe loopback.
9. Compression mode works after identity.
10. Frontend can start/stop and save audiogram notes.
11. Logs are reviewed for xruns.
12. Stop command leaves no stale JACK/openMHA processes.

## Known Gaps

- Actual sound card name must be confirmed on the target Pi.
- openMHA installation method may vary by OS image.
- Audiogram-to-gain-table upload is not yet wired into the web UI.
- Hearing-test tone/noise controls are not yet wired into the web UI.
- Calibration values in the reference config must not be assumed valid for new hardware.
