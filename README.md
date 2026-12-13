# VORTEX / Afterglow

A 90-second, six-part 64K intro for x86-64 Linux. The chrome lettering, 3D effects, tiny typeface, instruments and score are all in GNU assembly. The only library the executable links directly is SDL2. It presents the software framebuffer, delivers input and plays stereo PCM.

## Play

```sh
./afterglow
./afterglow --fullscreen --once
```

The first command opens a resizable 1280 × 720 window and loops. The second runs one lap in fullscreen. `./Play.sh` also works from outside the project folder and builds the executable if missing.

Use an x86-64 Linux desktop with SDL2 2.0.18 or newer, or a compatible SDL2 runtime such as Arch’s `sdl2-compat`. Keep the library available as `libSDL2-2.0.so.0`. The executable can be moved to a directory by itself. It loads no media or font files.

The show contains rapid motion, bright moving lights and high-contrast patterns.

| Key | Action |
| --- | --- |
| F or F11 | Toggle fullscreen |
| Space or P | Pause or resume picture and sound |
| M | Mute or unmute |
| C | Toggle phosphor glow and scanlines |
| 1 through 6 | Start a part |
| Left or Right | Move between parts |
| Esc or Q | Quit |

`--mute` starts with silent audio output. `--silent` skips the audio device entirely. If opening the device fails, the player falls back to the system clock. For the sharpest scanlines, use an integer multiple of 640 × 360.

## The running order

| Key | Start | Part | Main technique |
| --- | --- | --- | --- |
| 1 | 0 s | Afterglow | Beveled polygon logo, brush lettering and a sine scroller |
| 2 | 15 s | Causeway | A banked glider, perspective terrain and timing gates |
| 3 | 30 s | Polarity | A reflective torus knot inside a bilinear polar tunnel |
| 4 | 45 s | Still Water | 4,096 morphing points and a distorted reflection |
| 5 | 60 s | Disk in Orbit | A rolling ringed world, moon and a two-sided floppy |
| 6 | 75 s | Greetings | Copper bars, seven spinning balls and a return to the title |

The names in the greetings scroll are a salute to the old scene. This is an original production.

## Build and verify

```sh
make
make check
make pack
make preview
```

- `make` needs GNU Make, GNU binutils and the SDL2 runtime library. It assembles `src/main.s` in Intel syntax, links the stripped ELF and enforces a 64,000-byte limit. No assembler extensions beyond the generic x86-64 target are needed.
- `make check` uses Python 3 and its standard library. It consumes the entire video stream without storing a raw movie, checks direct seeks, tests invalid input and inspects the full stereo output. No display or sound device is needed.
- `make pack` uses GNU tar and XZ to produce `dist/afterglow-64k.tar.xz` with the executable, source, build files, tests and release notes. The archive has the same size limit.
- `make preview` uses FFmpeg with libx264 and AAC to create `dist/afterglow.mp4` and `dist/title.png`. Both are optional and excluded from the release. The movie uses the same frames and samples as the player.
- `make debug` keeps the assembler symbols and line information in `build/intro-gdb`.

## Under the hood

The score in `src/score.s` runs at 128 BPM. One sixteenth lasts 5,625 stereo sample frames. `src/music.s` synthesizes the complete loop on startup, using detuned oscillators, percussion, envelopes and stereo delays. The player follows the audio cursor, interpolating between callbacks.

`src/show.s` maps a sample position to a part and a beat phase. Each part can be reconstructed at any time. `src/cuts.s` overlaps the outgoing and incoming renderers. `src/finish.s` adds a separable glow and alternating scanlines using SSE2. Generated tables and work buffers use roughly 66 MiB of zero-initialized memory, separate from the on-disk executable.

### Raw exports

All three switches write binary data to standard output. Pipe it to a consumer or redirect it to a file.

| Switch | Output |
| --- | --- |
| `--frame N` | One 640 × 360 frame, BGR0, zero-based N from 0 to 5399 |
| `--video` | All 5,400 BGR0 frames in order at 60 fps |
| `--audio` | 48 kHz stereo signed 16-bit little-endian PCM |

For a still from the orbital flyby, run

```sh
./afterglow --frame 4380 | ffmpeg -f rawvideo -video_size 640x360 \
  -pixel_format bgr0 -i - -frames:v 1 orbit.png
```
