# Smartphone Feasibility: openMHA Wrapper

## Summary

Using openMHA on a smartphone is plausible, especially on Android, but it is not a direct reuse of the ARM Linux setup. The existing ARM support targets Debian/Ubuntu-style ARM Linux systems where openMHA can use ALSA, JACK, PortAudio, normal shared libraries, and shell/runtime services. Android uses a different C library, app packaging model, permission model, audio stack, and lifecycle.

The most realistic smartphone path is an Android native prototype that embeds a limited openMHA engine and uses Android's low-latency native audio APIs through Oboe/AAudio. Treat it as a separate sub-project after the Raspberry Pi prototype proves the wrapper behavior and signal chain.

## What Carries Over

These parts are reusable in principle:

- openMHA core processing model.
- openMHA configuration language concepts.
- selected openMHA processing plugins such as `gain`, `mhachain`, `overlapadd`, `dc`, `fftfilterbank`, `transducers`, and similar algorithm plugins.
- TCP-style control concepts, though an Android app may expose controls directly instead.
- The profile idea: sample rate, fragment size, chain config, safe startup gain, logging, and test metadata.

These parts do not carry over directly:

- JACK runtime.
- ALSA IO.
- Linux shell service model.
- Debian ARM packages.
- Desktop-style dynamic plugin discovery unless carefully adapted for Android packaging.

## Local openMHA Clues

The local openMHA source has no Android target, but it has two useful architectural clues:

- `openMHA/rules.mk` says iOS requires plugins to be statically linked into the app via `MHA_STATIC_PLUGINS=yes`.
- `openMHA/mha/plugins/io/Makefile` makes IO backends pluggable: file, parser, PortAudio, TCP, JACK, ALSA, dummy, and related modules.

For Android, that implies the cleanest route is:

1. Build openMHA core and selected processing plugins as native Android libraries.
2. Statically link selected plugins instead of relying on filesystem plugin loading.
3. Add a new Android audio IO backend, probably `MHAIOOboe`, that feeds Android audio callbacks into openMHA.

## Android Audio Backend

Android's recommended native low-latency path is Oboe, which wraps AAudio on newer Android versions and falls back to OpenSL ES where needed. AAudio is the Android C API designed for high-performance low-latency streams. OpenSL ES is deprecated for new development; Oboe is the practical wrapper.

Important Android constraints:

- Use native C++ audio callbacks.
- Avoid blocking, allocation, logging, file IO, or locks in the audio callback.
- Prefer 48 kHz, or use Oboe sample-rate conversion.
- Request low-latency performance mode.
- Request exclusive sharing mode when available, but handle fallback.
- Use headphones for monitoring; phone speakers plus mic will feed back.
- Device-to-device latency varies substantially.

## Architecture Options

### Option A: Standalone Android App

This is the real smartphone product path.

Architecture:

- Kotlin/Java UI for controls and permissions.
- C++ JNI layer for openMHA engine lifecycle.
- Oboe/AAudio full-duplex audio engine.
- openMHA statically linked core and selected plugins.
- App-owned config files/assets for known chains.
- Safe startup state: muted output.

Pros:

- Works as a normal Android app.
- Can use phone mic/headset mic and headphones.
- Best chance for low latency on modern Android.
- Good long-term product direction.

Cons:

- Requires a real Android port.
- Needs new `MHAIOOboe` or equivalent audio callback bridge.
- Dynamic plugin loading and some dependencies need adaptation.
- Latency and routing vary by device.

### Option B: Android App As Remote Control For Raspberry Pi

This is much easier and useful sooner.

Architecture:

- Raspberry Pi runs openMHA.
- Android app controls profiles/gain/mute/recording over TCP/HTTP/WebSocket.
- Audio still happens on Pi hardware.

Pros:

- Fastest Android-adjacent prototype.
- Avoids Android low-latency audio risk.
- Builds on the existing wrapper.

Cons:

- Smartphone is not the hearing-aid processor.
- Requires Pi hardware.

### Option C: Android App Streams Audio To Pi Or Server

This is usually not attractive for hearing-aid use.

Pros:

- Keeps openMHA on Linux.
- Avoids native Android openMHA build initially.

Cons:

- Network latency and jitter are unsuitable for hearing-aid monitoring.
- Not a strong prototype for wearable usage.

### Option D: Termux/Linux-on-Android Experiment

This may be useful only as a curiosity.

Pros:

- Might compile parts of openMHA on a phone.
- Quick way to test build portability.

Cons:

- Not a deployable Android app.
- Audio routing and latency will be poor or inconsistent.
- Unlikely to represent real smartphone feasibility.

## Recommended Path

Do not start with a full smartphone port yet. Use this sequence:

1. Finish Raspberry Pi prototype with the wrapper and a known openMHA chain.
2. Define a minimal algorithm chain for mobile: `gain` first, then simple dynamic compression, then calibrated transducers.
3. Create an Android feasibility spike that only proves full-duplex audio callback -> openMHA gain -> audio output.
4. If the spike works, add config loading and a small UI.
5. Only after that, add more plugins and fitting/calibration controls.

## Minimal Android Spike

Goal: prove openMHA can process live phone audio in a native Android app.

Scope:

- Android Studio project.
- Kotlin activity with start/stop and gain slider.
- Native C++ library using Oboe.
- Build only the minimum openMHA components needed for a gain chain.
- Static plugin registration or direct processor construction.
- Full-duplex audio callback using headset mic/input and headphone output.
- Safe startup gain, e.g. `-60 dB`.

Success criteria:

- App starts without crashing.
- Headphones receive processed mic signal.
- Gain can be changed from UI without callback glitches.
- End-to-end latency is subjectively usable for monitoring tests.
- CPU load is acceptable for at least 10 minutes.

Non-goals:

- Full openMHA plugin catalog.
- Calibration-grade hearing aid behavior.
- Play Store readiness.
- Bluetooth headset support. Bluetooth latency is too high for this prototype.

## Main Risks

- Android is not a GNU/Linux audio environment; ALSA/JACK profiles do not apply.
- openMHA dynamic plugin loading may need static linking and explicit registration.
- Some openMHA dependencies may not be Android-ready.
- Android audio callbacks require strict realtime-safe coding.
- Phone microphone and headphone routing varies by manufacturer.
- Built-in phone speaker output will feed back into the mic.
- AGPL licensing obligations matter if distributing an app that includes openMHA.

## Practical Decision

Smartphone support is worth exploring, but the first smartphone deliverable should be either:

1. An Android remote-control app for the Raspberry Pi wrapper, if we want quick user-facing value.
2. A standalone Android native audio spike with only a gain chain, if we want to test true on-phone processing.

The second path is technically more interesting but materially larger than the current Linux wrapper work.

## References

- Android AAudio: https://developer.android.com/ndk/guides/audio/aaudio/aaudio
- Android audio latency: https://developer.android.com/ndk/guides/audio/audio-latency
- Android low-latency audio with Oboe: https://developer.android.com/games/sdk/oboe/low-latency-audio
- Android OpenSL ES deprecation note: https://developer.android.com/ndk/guides/audio/opensl

