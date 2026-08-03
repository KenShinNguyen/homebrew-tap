# kenshinnguyen/homebrew-tap

A Homebrew tap with a performance-tuned [mpv](https://mpv.io) and the media
stack it sits on, built from source and tuned for the machine that runs the
build. Aimed primarily at macOS (Apple Silicon and Intel); the formulae also
carry Linux dependencies and build fine there.

| Formula      | What it is                                              |
| ------------ | ------------------------------------------------------- |
| `mpv`        | The player, plus a macOS `mpv.app` bundle               |
| `ffmpeg`     | Full-fat FFmpeg (GPL + nonfree), with the `tools/` extras |
| `libass`     | ASS/SSA subtitle renderer                               |
| `libplacebo` | GPU video rendering primitives used by `vo=gpu-next`    |
| `libmysofa`  | SOFA HRTF reader, used by FFmpeg's `sofalizer`          |

`mpv`, `ffmpeg` and `libplacebo` here **replace** the homebrew-core formulae of
the same name, and depend on each other within this tap.

## Install

```sh
brew tap kenshinnguyen/tap
brew install kenshinnguyen/tap/mpv
```

That pulls in this tap's `ffmpeg`, `libass` and `libplacebo` as well. Expect a
long first build: everything in this tap compiles from source.

On macOS, link the app bundle into `/Applications` (Homebrew cannot write there
itself). The symlink keeps working across upgrades:

```sh
ln -sfn "$(brew --prefix mpv)/mpv.app" /Applications/mpv.app
```

## How these differ from homebrew-core

- **Tuned for the host CPU.** Every formula compiles with `-mcpu=native`
  (ARM) or `-march=native -mtune=native` (Intel), LTO, and `-O3`. Swift code in
  mpv is built with `-O -wmo`.
- **No bottles, ever.** The binaries these produce use instructions that may not
  exist on another machine. Do not publish bottles from this tap, and do not
  copy the installed kegs to a different Mac.
- **More codecs and features.** FFmpeg is built with `--enable-gpl
  --enable-nonfree --enable-version3` and a large codec set; mpv is built with
  Vapoursynth, libarchive, DVD, Blu-ray, JavaScript (MuJS), LuaJIT and the
  macOS-native backends.
- **Features are pinned, not auto-detected.** Anything backed by a declared
  dependency is passed `enabled`, so a missing library fails the build instead
  of silently producing an mpv without it. Anything *not* declared as a
  dependency (`cdda`) is pinned to `disabled`, so a build cannot link against a
  keg the formula does not depend on — that is the usual cause of a
  "Library not loaded" error after an unrelated `brew upgrade`.

### macOS features enabled in `mpv`

`cocoa`, `coreaudio`, `avfoundation`, `gl-cocoa`, `swift-build`,
`videotoolbox-gl`, `videotoolbox-pl`, `macos-cocoa-cb` (the `vo=libmpv`
backend), `macos-media-player` (Now Playing / media keys) and `macos-touchbar`.
The bundle is registered with the `games` category so macOS Game Mode applies.

## Options

| Command                                              | Effect                                          |
| ---------------------------------------------------- | ----------------------------------------------- |
| `brew install --with-sdl2-compat kenshinnguyen/tap/mpv`  | Build mpv's SDL2 gamepad input support      |
| `brew install --with-fontconfig kenshinnguyen/tap/libass` | Use fontconfig instead of Core Text on macOS |

### `HOMEBREW_TAP_FAST_MATH`

These formulae default to `-O3`. `-Ofast` implies `-ffast-math`, which relaxes
IEEE floating-point semantics that audio/video DSP code depends on — FFmpeg
upstream does not support it, and it can silently produce wrong output rather
than failing. If you want it anyway:

```sh
HOMEBREW_TAP_FAST_MATH=1 brew install --build-from-source kenshinnguyen/tap/mpv
```

## Keeping up to date

```sh
brew update && brew upgrade
```

Every formula has a `livecheck` block, so upstream releases can be found with:

```sh
brew livecheck --tap kenshinnguyen/tap
```

## Credits

The optimisation approach and much of the formula content originate from
[deus0ww/homebrew-tap](https://github.com/deus0ww/homebrew-tap), which in turn
builds on [Homebrew/homebrew-core](https://github.com/Homebrew/homebrew-core).
