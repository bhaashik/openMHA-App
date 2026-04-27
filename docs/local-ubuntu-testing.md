# Local Ubuntu Testing

This local pass is for getting familiar with the wrapper and openMHA control flow before moving to Raspberry Pi.

## What Works Locally

Three local profiles are available:

- `ubuntu-file`: runs openMHA with file IO and writes a processed WAV file.
- `ubuntu-jack-dummy`: starts JACK with the dummy backend and starts openMHA as a controllable live service.
- `ubuntu-hda-pch`: starts JACK against the laptop HDA Intel PCH analog device and runs an audible live gain chain.

The Codex sandbox does not expose ALSA sound cards, so `ubuntu-hda-pch` needs to be run from your normal terminal. The dummy live profile validates wrapper behavior inside restricted sessions; the HDA profile is the local audible test before Raspberry Pi.

## One-Command Smoke Test

Run:

```bash
./scripts/local-smoke-test.sh
```

Expected behavior:

- `runtime/output/ubuntu-file-gain-out.wav` is created.
- `ubuntu-jack-dummy` starts.
- `mha.gain.gains?val` returns the current gain.
- Gain can be changed over openMHA TCP control.
- The dummy live profile is stopped at the end.

## Manual File Test

```bash
./scripts/start-profile.sh ubuntu-file
./scripts/status.sh ubuntu-file
file runtime/output/ubuntu-file-gain-out.wav
```

The output file is generated from `/usr/share/openmha/examples/00-gain/1speaker_diffNoise_2ch.wav` using the local gain config in `configs/ubuntu-file/gain-file.cfg`.

## Manual Live-Control Test

Start:

```bash
./scripts/start-profile.sh ubuntu-jack-dummy
./scripts/status.sh ubuntu-jack-dummy
```

Query gain:

```bash
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains?val"
```

Change gain:

```bash
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains=[-30 -30]"
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains?val"
```

Return to muted-safe gain:

```bash
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains=[-60 -60]"
```

Stop:

```bash
./scripts/stop-profile.sh ubuntu-jack-dummy
```

## Laptop HDA Audible Test

Your laptop reports:

- Playback: `card 0: PCH`, `device 0: ALC295 Analog`
- Capture: `card 0: PCH`, `device 0: ALC295 Analog`

That maps to JACK device `hw:0,0`, represented by `profiles/ubuntu-hda-pch.env`. The laptop profile intentionally starts with a larger buffer and non-realtime JACK for functional testing. We can reduce latency after basic input/output is audible.

Start muted-safe:

```bash
./scripts/start-profile.sh ubuntu-hda-pch
./scripts/status.sh ubuntu-hda-pch
```

Check the configured gain:

```bash
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains?val"
```

It should initially be:

```text
[-60 -60]
(MHA:success)
```

Raise gently only after lowering laptop speaker/headphone volume:

```bash
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains=[-40 -40]"
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains=[-30 -30]"
```

Return to muted-safe:

```bash
./scripts/send-command.sh ubuntu-hda-pch "mha.gain.gains=[-60 -60]"
```

Stop:

```bash
./scripts/stop-profile.sh ubuntu-hda-pch
```

Verified on the Ubuntu 24.04 laptop:

- `./scripts/start-profile.sh ubuntu-hda-pch` starts successfully.
- `./scripts/status.sh ubuntu-hda-pch` reports both JACK and openMHA running.
- `mha.gain.gains?val` returns `[-60 -60]`.
- Gain updates to `[-40 -40]` and `[-30 -30]` succeed.
- `./scripts/stop-profile.sh ubuntu-hda-pch` stops the profile cleanly.
- `./scripts/jack-output-tone.sh 5` produces audible headphone clicks.
- Speaking into the laptop microphone is heard in headphones in realtime through openMHA.

For repeated manual tests, use:

```bash
./scripts/laptop-safe-test.sh
```

It starts the HDA profile, forces muted-safe gain, prints suggested gain commands, and restores safe gain before stopping when you press Enter.

If JACK fails with a device-busy error, PipeWire or another desktop audio service is probably holding `hw:0,0`. Capture the log first:

```bash
sed -n '1,180p' runtime/logs/ubuntu-hda-pch-jack.log
```

Then either close audio-using applications or temporarily stop desktop audio while testing:

```bash
systemctl --user stop pipewire-pulse wireplumber pipewire
./scripts/start-profile.sh ubuntu-hda-pch
```

Restart desktop audio after testing:

```bash
./scripts/stop-profile.sh ubuntu-hda-pch
systemctl --user start pipewire wireplumber pipewire-pulse
```

If JACK starts but reports real-time scheduling warnings, the test may still run. For better low-latency behavior, add your user to the `audio` group and log out/in:

```bash
sudo usermod -aG audio bhaashik
```

The following warning is expected on the current laptop setup and is not a blocker for functional testing:

```text
Cannot create RT messagebuffer thread: Operation not permitted
Messagebuffer not realtime; consider enabling RT scheduling for user
```

It means JACK/openMHA cannot use realtime scheduling privileges in the current user/session. The current `ubuntu-hda-pch` profile uses larger buffers and `JACK_REALTIME=no` to prioritize functional testing over low latency. We can tune realtime scheduling later before Raspberry Pi comparison.

## If You Do Not Hear Anything

Keep `./scripts/laptop-safe-test.sh` running in the first terminal, then use a second terminal.

Check JACK routing and logs:

```bash
./scripts/jack-diagnostics.sh ubuntu-hda-pch
```

Expected JACK connections should include:

```text
system:capture_1
   MHA:in_1
system:capture_2
   MHA:in_2
MHA:out_1
   system:playback_1
MHA:out_2
   system:playback_2
```

Test whether JACK output reaches the headphones independently of openMHA:

```bash
./scripts/jack-output-tone.sh 5
```

If you do not hear the metronome clicks, the problem is playback routing or ALSA mixer selection, not openMHA. Open `alsamixer`, select card `HDA Intel PCH`, and check headphone/speaker mute and volume while JACK is running.

If you hear the metronome clicks but not your voice, the problem is capture routing or mic level. In `alsamixer`, press `F4` for capture controls and check that the internal mic/capture source is selected and unmuted.

## Moving From Local To Raspberry Pi

Once the local behavior is clear, the same wrapper commands map to the Pi profile:

```bash
./scripts/build-helpers.sh
./scripts/start-profile.sh raspberry-pi
./scripts/status.sh raspberry-pi
./scripts/send-command.sh raspberry-pi "mha.transducers.mhachain.altplugs.select?val"
./scripts/stop-profile.sh raspberry-pi
```

Before listening on Raspberry Pi, keep output muted or physically disconnected until JACK ports, levels, and calibration are verified.
