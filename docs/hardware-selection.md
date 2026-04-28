# Hardware Selection Notes

## Recommended Order

1. Raspberry Pi with a known-good stereo audio interface.
2. Raspberry Pi with a class-compliant multichannel USB audio interface if more channels are needed.
3. BeagleBone only if a suitable multichannel audio cape/interface is available.
4. Smartphone as remote control first; standalone Android audio processing later.

## Raspberry Pi

Raspberry Pi is the best first target because it is easy to source, easy to configure, and good enough to validate the wrapper/frontend workflow.

Best uses:

- usability validation;
- browser frontend testing;
- stereo live audio loop;
- audiogram entry;
- fitting workflow;
- recording/playback testing;
- basic dynamic compression experiments.

Limitations:

- channel count depends on USB/I2S sound card;
- latency depends heavily on interface and tuning;
- not ideal for multichannel beamforming unless paired with a reliable multichannel interface.

## BeagleBone Without Cape4all

BeagleBone alone does not provide a complete hearing-aid audio path. The useful channel count depends on the attached audio cape or USB interface.

Practical expectations:

| Setup | Practical channels | Assessment |
| --- | ---: | --- |
| BeagleBone alone | Not useful for this prototype | No suitable built-in analog hearing-aid path |
| Simple audio cape | Usually 1-2 in / 2 out | Similar to Raspberry Pi stereo |
| USB audio interface | Device-dependent | Practical if ALSA-visible and stable |
| Multichannel cape | Device-dependent | Useful if available and driver-supported |
| Cape4all | 6 in / 4-6 out | Best known openMHA research path, but not locally available |

If Cape4all is not available in India, do not move to BeagleBone only for the board. A Raspberry Pi with a good USB multichannel interface may be easier and faster.

## BeagleBone With Cape4all

Cape4all remains the best-matched BeagleBone path for published openMHA hearing-aid research:

- multichannel analog input/output;
- integrated microphone preamp path;
- ALSA driver path;
- lower-latency research target;
- suitable for beamforming/spatial experiments.

Use it if it becomes available. Otherwise keep BeagleBone as a later hardware profile.

## Channel Targets

For post-Raspberry-Pi hardware, target:

```text
Minimum: 4 input / 2 output
Better:  4 input / 4 output
Ideal:   6 input / 4 output or more
```

Non-negotiable requirements:

- ALSA-visible capture and playback;
- full-duplex operation;
- stable 48 kHz operation;
- documented channel mapping;
- repeatable startup after reboot;
- acceptable latency under JACK or direct ALSA.

## Smartphone

The smartphone plan has two tracks:

- near term: phone browser/app controls Raspberry Pi over the frontend/API;
- later: native Android app using Oboe/AAudio and a statically linked openMHA subset.

Bluetooth streaming and AI/noise layers should come after the baseline wired/audio-interface prototype is stable.
