# VORTEX / Afterglow

[![A chrome VORTEX logo above a neon wireframe valley](../media/title.png)](../media/afterglow.mp4?raw=true)

**[Watch the full demo](../media/afterglow.mp4?raw=true)** · 90 seconds · Stereo · 9.9 MB

Afterglow is a 64K intro for Linux x86-64. The 38,224-byte executable draws six scenes and synthesizes a 128 BPM soundtrack in assembly. SDL2 handles the window, input and audio output. The demo loads no artwork, samples or fonts.

## Run from source

On an x86-64 Linux desktop with GNU Make, GNU binutils and the SDL2 runtime installed, run

```sh
git clone https://github.com/gumuller/64kb-demo.git
cd 64kb-demo
./Play.sh --fullscreen --once
```

The launcher builds the executable on first use. Omit `--once` to loop. Press **1–6** to jump between scenes, **Space** to pause, **C** to toggle the CRT effect and **Esc** to quit.

The show contains rapid motion, bright moving lights and high-contrast patterns.

## Inside the intro

Follow a glider through a wireframe valley, dive into a mirrored tunnel, then watch 4,096 points form a heart over water. A floppy disk tumbles past a ringed planet before the checkerboard finale.

- [Player](../src/main.s) · [Timeline](../src/show.s) · [Software renderer](../src/pixels.s) · [Synthesizer](../src/music.s) · [Tracker score](../src/score.s)
- [Build, controls, tests and video export](../README.md) · [Scene release notes](../AFTERGLOW.NFO)

`make check` verifies the soundtrack and all 5,400 frames. `make pack` puts the executable, source and documentation into a single archive under 64,000 bytes. The recording and title image are for this page and stay out of the archive.
