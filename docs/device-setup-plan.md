# openMHA Wrapper Device Setup Plan

## Goal

Build an easily usable prototype wrapper around openMHA for low-latency hearing-aid processing on small Linux boards. The first target is Raspberry Pi because the local `hearingaid-prototype` project already provides a stereo Pi setup. BeagleBone Black with Cape4all is the best documented multichannel openMHA research path, but Cape4all is not currently available locally, so the practical post-Raspberry-Pi hardware path should also consider class-compliant multichannel USB audio interfaces or other ALSA-supported multichannel capes. Android is intentionally out of scope for this phase and should be treated as a later sub-project.

This plan is based on the local references in `references/`, the local `openMHA/` source tree, and the local `hearingaid-prototype/` tree.

## Key Findings From References

openMHA is the core runtime and plugin host. It is configured through text configuration files or TCP commands, supports real-time processing, commonly uses JACK for live audio, and can also use direct ALSA IO. Its major parts are the `mha` command-line host, signal-processing plugins, IO modules, and `libopenmha`.

The Raspberry Pi prototype path is represented by `hearingaid-prototype/`. It uses Raspberry Pi 3, a low-latency Audio Injector style sound card, JACK, openMHA, GNU Octave tools, helper JACK clients, WiFi/SSH, optional Bluetooth remote control, and shell scripts to start the live system.

The BeagleBone path is represented by the Cape4all references and the openMHA PHL example. Cape4all is a BeagleBone Black multichannel audio cape with six physical inputs and four to six outputs. It exposes regular ALSA devices through its driver, has integrated microphone preamps, and is designed for lower and more stable latency than USB audio. If Cape4all cannot be sourced, BeagleBone should not be assumed superior to Raspberry Pi; the attached audio interface becomes the deciding factor.

Calibration is not optional for meaningful hearing-aid testing. openMHA assumes physical units internally; the `transducers` plugin is the calibration boundary for input/output peak levels and FIR correction filters. Accurate calibration needs measurement hardware, a quiet environment, and conservative output limits.

## Prototype Strategy

Use the wrapper app as an orchestration layer first, not as a rewrite of openMHA.

The wrapper should:

1. Detect the hardware profile.
2. Prepare runtime parameters for that profile.
3. Start JACK or direct ALSA as appropriate.
4. Start `mha` with the correct config.
5. Connect or verify audio routes.
6. Expose a simple local control surface for mode, gain profile, mute/live, record, playback, and restart.
7. Save logs and test metadata for manual evaluation.

The wrapper should not initially implement DSP itself. openMHA already supplies the runtime and algorithms; the wrapper should make setup, startup, control, and testing repeatable.

## Hardware Profiles

## Raspberry Pi vs BeagleBone Capability Positioning

The Raspberry Pi and BeagleBone/Cape4all targets should not be treated as identical hardware versions of the same product.

The Raspberry Pi profile is the first usability prototype. It is suitable for validating the wrapper, web frontend, safe startup, live audio loop, mute/live controls, identity/compression switching, audiogram entry, gain-table fitting, recording/playback tests, and manual hearing-aid workflow. Its main constraints are the selected USB or I2S audio interface, available channel count, practical latency, and feedback stability.

The BeagleBone Black plus Cape4all profile is the more research-grade multichannel platform when Cape4all hardware is available. It is better suited for controlled calibration, lower and more stable latency, multichannel microphone input, beamforming or spatial-processing experiments, and closer reproduction of the published Cape4all/openMHA workflows.

Most openMHA software features are shared because both platforms run Linux and openMHA. The functional difference is primarily the audio hardware profile: Raspberry Pi will normally be stereo and easier to use; BeagleBone/Cape4all can expose more physical channels and a more hearing-aid-focused audio path.

| Area | Raspberry Pi | BeagleBone Black + Cape4all |
| --- | --- | --- |
| Primary role | First usable prototype | Research-grade multichannel platform |
| Audio hardware | USB or I2S sound card | Dedicated Cape4all audio cape |
| Typical channels | 2 input / 2 output | More physical input/output channels |
| Latency | Hardware-dependent; good enough for usability testing if tuned | Designed for lower and more stable latency |
| Calibration | Possible, but depends heavily on headset and sound card | Better suited for controlled calibrated setups |
| Wrapper/frontend | Same wrapper and frontend should control it | Same wrapper and frontend should control it |
| Advanced algorithms | Limited by stereo hardware and CPU budget | Better target for beamforming/spatial processing |

Practical decision: validate the same user-facing workflow on Raspberry Pi first. Move serious multichannel, calibration, and beamforming work to BeagleBone/Cape4all only if suitable multichannel hardware is available. If Cape4all remains unavailable, test Raspberry Pi with a known-good multichannel USB audio interface before investing in a new BeagleBone profile.

### Raspberry Pi Profile

Initial target hardware:

- Raspberry Pi 3 or newer.
- Raspberry Pi OS or Debian-based ARM OS.
- Low-latency supported audio interface. The local prototype defaults to `audioinjectorpi`.
- Binaural microphones/earphones and suitable pre-amplifier if the audio card expects line input.
- USB power bank for portable testing.
- SSH/WiFi access for control and logs.

Initial software:

- openMHA from the openMHA apt repository where possible.
- JACK 2.
- GNU Octave for existing prototype tools.
- `gcc`, `libjack-jackd2-dev`, `netcat`, `ucspi-tcp` or equivalent `tcpserver`, `flite` if text-to-speech is retained.

Starting point:

- `hearingaid-prototype/start.sh`
- `hearingaid-prototype/openMHA.cfg`
- `hearingaid-prototype/commander.sh`
- `hearingaid-prototype/netcommand.sh`
- `hearingaid-prototype/make.sh`

Current Pi defaults from the prototype:

- Sound device: `audioinjectorpi`
- Sample rate: `48000`
- JACK fragment size: `48`
- JACK periods: `2`
- openMHA TCP control: `127.0.0.1:33337`
- Network command server: `0.0.0.0:33338`
- openMHA IO: `MHAIOJack`
- Algorithm chain: calibration through `transducers`, high-pass filtering, dynamic compression, optional identity path, playback, and recording.

### BeagleBone Black Profile

Ideal target hardware:

- BeagleBone Black.
- Cape4all audio cape when available.
- Hearing-aid microphone/receiver hardware compatible with Cape4all inputs and outputs.
- SD image or Debian-based system with Cape4all kernel/device-tree/driver support.

Initial software:

- openMHA.
- Cape4all ALSA driver/device-tree support.
- JACK if using the Cape4all paper flow, or direct ALSA if using the PHL example profile.
- Real-time tuned system image or low-latency configuration.

Non-Cape4all alternative:

- Do not use BeagleBone alone for this prototype.
- Select an ALSA-visible full-duplex audio interface first.
- Minimum useful channel target: 4 input / 2 output.
- Better target: 4 input / 4 output.
- Ideal target: 6 input / 4 output or more.
- Validate raw ALSA capture/playback before openMHA.

Starting point:

- Cape4all reference flow from `references/LAC2018cape4all.pdf`.
- openMHA PHL config in `openMHA/examples/17-PHL-generic-hearing-aid/`.

Important BeagleBone constraints:

- Cape4all appears as an ALSA device with eight channels, but only six correspond to physical channels in the documented TDM workaround.
- Valid sample rates are constrained by the BeagleBone/Cape4all clocking. The paper calls out rates such as 24 kHz and 48 kHz, while 22.05 kHz and 44.1 kHz are not valid.
- The paper reports reliable operation around 32 kHz, 128 samples, 4 ms buffer before further optimization. The saved article reports lower latency with more optimized settings.
- The PHL example uses direct ALSA, eight input channels, `srate=24000`, `fragsize=55`, and `MHAIOalsa`.

## Wrapper App Shape

Use a small Linux service plus a local command/control layer.

Recommended first implementation:

- `profiles/raspberry-pi.yaml`
- `profiles/beaglebone-cape4all.yaml`
- `configs/pi/openMHA.cfg`
- `configs/beaglebone/index.cfg`
- `scripts/build-helpers.sh`
- `scripts/start-profile.sh`
- `scripts/stop-profile.sh`
- `scripts/status.sh`
- `scripts/send-command.sh`
- `systemd/openmha-wrapper.service`

The wrapper can be shell-first initially because the existing prototype is shell-based and the main risk is hardware/audio setup, not application framework complexity. Once manual testing stabilizes, replace or wrap the shell commands with a Python CLI or small web UI.

Profile fields should include:

- `backend`: `jack` or `alsa`
- `sound_device`
- `sample_rate`
- `fragment_size`
- `periods`
- `mha_config`
- `mha_host`
- `mha_port`
- `requires_helpers`
- `jack_connections`
- `calibration_profile`
- `control_port`

## Phase 1: Raspberry Pi Bring-Up

1. Flash Raspberry Pi OS Lite.
2. Enable SSH and configure WiFi.
3. Add the openMHA apt repository for ARM Debian systems.
4. Install `openmha`, `openmha-examples`, JACK, Octave, compiler tools, JACK dev headers, and command tools.
5. Add the user to the `audio` group.
6. Configure low-latency limits for the audio group.
7. Confirm the sound card appears in ALSA with `aplay -l` and `arecord -l`.
8. Compile helper clients using the prototype `make.sh`.
9. Start JACK manually with conservative settings first.
10. Start openMHA with the prototype config.
11. Connect JACK ports or let the wrapper connect them.
12. Verify capture, playback, mute, gain profile switching, and recording.
13. Measure practical latency and CPU load.
14. Convert manual commands into a systemd-managed wrapper service.

Conservative first Pi settings:

- Start with `48000`, `-p 128`, `-n 2` if the current `48` frame setting is unstable.
- Move toward `48000`, `-p 48`, `-n 2` only after dropouts are under control.
- Keep the dynamic-compression chain disabled or set to identity for first audio safety tests.

Manual success criteria:

- Board boots without GUI.
- Wrapper starts and reports running status.
- Audio input appears at openMHA.
- Processed output is audible at safe volume.
- Mute and live toggles work.
- Restart does not leave stale JACK or `mha` processes.
- Logs contain JACK xruns, openMHA startup output, and wrapper actions.

## Phase 2: Raspberry Pi Usability Prototype

1. Replace hard-coded values in `start.sh` with profile variables.
2. Avoid unconditional `killall` behavior in the wrapper; track process IDs or use systemd units.
3. Keep a safe boot state: muted output until the user explicitly enables live audio.
4. Add a CLI with commands: `start`, `stop`, `restart`, `status`, `mute`, `live on/off`, `gain-profile`, `record`, `play-test`, `logs`.
5. Add a local web UI only after the CLI path is stable.
6. Store test sessions with timestamp, hardware profile, config hash, JACK settings, openMHA config, and notes.

Recommended first UI scope:

- Status: running/stopped, profile, sample rate, buffer, xruns if available.
- Controls: start, stop, restart, mute, live, select gain table, start/stop recording.
- Diagnostics: audio devices, JACK ports, recent logs.

## Phase 3: Calibration and Safety

1. Use temporary conservative calibration before human listening.
2. Add output limiting through openMHA `transducers.calib_out.do_clipping`.
3. Document the actual microphone, receiver, sound card, amplifier, and fitting hardware.
4. Follow the openMHA calibration manual for output response measurement.
5. Generate and store calibration profiles per hardware set.
6. Treat each hardware setup as unique; do not reuse calibration values blindly across devices.
7. Add a startup volume cap and a one-command emergency mute.

Minimum safety gate before manual listening:

- Output starts muted.
- Known test tone/playback level is verified.
- Peak output is limited.
- Feedback test is run at safe gain.
- A physical volume control or disconnect path is available.

## Phase 4: BeagleBone Bring-Up

1. Confirm Cape4all hardware availability.
2. Start from the Cape4all Debian/driver image if available; otherwise prepare Debian with the Cape4all kernel/device-tree/ALSA driver.
3. Verify ALSA device presence and channel count.
4. Test raw capture/playback with ALSA before starting openMHA.
5. Choose runtime path:
   - `MHAIOalsa` first if using the PHL example and direct ALSA is stable.
   - JACK if profile parity with Raspberry Pi is more important or if routing helper clients is needed.
6. Adapt `openMHA/examples/17-PHL-generic-hearing-aid/` paths away from `/etc/mahalia/` into the wrapper config directory.
7. Create channel maps for Cape4all physical channels.
8. Start with simple gain/identity config before enabling ADM, coherence filtering, compression, or frequency shifting.
9. Add calibration profile for the exact headset and cape.
10. Run the same manual test matrix as Raspberry Pi.

Recommended BeagleBone first settings:

- For Cape4all direct ALSA/PHL path: start near `srate=24000`, `fragsize=55`.
- For JACK/Cape4all path: start with conservative buffer sizes, then test toward documented low-latency values.
- Avoid 44.1 kHz family sample rates.

## Manual Test Matrix

Run the same matrix on Raspberry Pi first, then repeat on BeagleBone.

1. Boot and service startup.
2. Audio device detection.
3. JACK or ALSA backend startup.
4. openMHA config load.
5. Safe muted startup.
6. Live audio enable.
7. Live audio disable.
8. Gain profile switch.
9. Identity path switch.
10. Dynamic compression path switch.
11. Playback injected test sound.
12. Short recording.
13. Feedback/loop stability check.
14. CPU load under 5 minutes of processing.
15. xrun/dropout count.
16. Round-trip latency estimate.
17. Power-cycle recovery.
18. Hot restart recovery.

## Decision Points After Raspberry Pi Test

If Raspberry Pi latency and stability are acceptable, keep the Pi wrapper as the first user-facing prototype and make BeagleBone the advanced multichannel profile.

If Raspberry Pi has unacceptable latency or unstable USB/I2S audio behavior, narrow the Pi scope to usability testing and move serious hearing-aid evaluation to BeagleBone/Cape4all.

If existing `hearingaid-prototype` scripts are enough after profile cleanup, avoid building a large app. A small wrapper service plus simple control UI is likely sufficient.

If users need non-technical operation, add a web UI and systemd service after the command-line wrapper has passed manual tests.

## Open Questions

- Which Raspberry Pi model and exact sound card will be used first?
- Since Cape4all is not locally available, which ALSA-supported multichannel USB interface or cape should be evaluated next?
- Will the first prototype use real hearing-aid receivers/microphones or safer headphones/microphones for bring-up?
- What calibration equipment is available?
- Is the intended first control surface SSH/CLI, local web UI, Bluetooth remote, or all three?
- Should the first wrapper preserve the Octave UI or replace it with a simpler web/CLI control layer?

## Recommended Next Build Step

Create a Raspberry Pi wrapper skeleton around `hearingaid-prototype/start.sh` with profile-based configuration and systemd support. Keep the first iteration focused on repeatable startup, safe mute/live control, status reporting, and logs. After that runs manually on the Pi, decide whether a web UI is necessary or whether the wrapper service is sufficient.
