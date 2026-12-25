# .tapkokit

How a `.tapkokit` kit file for the [Tapko](https://tapko.davidguva.se) drum sampler (iPhone, iPad, AUv3) is built and read.

A `.tapkokit` file is a plain ZIP archive with a `kit.json` (the kit and its pads) and a `Samples/` folder with the audio files:

```
MyKit.tapkokit (ZIP)
├── kit.json
└── Samples/
    ├── kick.wav
    └── snare.wav
```

## The specification

- **[TAPKOKIT_FORMAT.md](TAPKOKIT_FORMAT.md)**: the full specification (spec version 1.5, current for Tapko 4.0 and the 4.1 in development): archive layout, every `kit.json` key with its range and default, ZIP and audio requirements, default MIDI notes, compatibility rules and a validation checklist.
- **[TAPKOKIT_FORMAT.html](TAPKOKIT_FORMAT.html)**: the same as a web page with a short overview. It is the page Tapko saves from Support → Kits & Media → Kit File Specification. Download it and open it in a browser.

## Examples

- [`examples/basic/kit.json`](examples/basic/kit.json): the spec's example (EQ, sends, velocity layers, round robin, choke group).
- [`examples/tapko-4.0/kit.json`](examples/tapko-4.0/kit.json): Tapko 4.0 features: loop pads (synced, Keep Pitch, Start on Bar and on Loop End, Loop Start), a Play While Held pad, a reversed pad, Sound FX, pad bank B (`bankPads`), a velocity curve, a category and function pads (Change Bank, Stop All Loops with a MIDI note, sends and Sound FX).
- [`examples/tapko-4.1/kit.json`](examples/tapko-4.1/kit.json): Tapko 4.1 features (not released yet): Output FX on the whole kit, the Bass shaper Sound FX, and function pads for Output FX sections, Glitch (Stutter, Tape Stop) and Bass.

The examples name samples that aren't included; put your own files in `Samples/` under those names, then zip `kit.json` and `Samples/` and rename the zip to `.tapkokit`.

## What changed in Tapko 4.0

Every key is optional, `version` stays `2`, and older Tapko versions ignore keys they don't know, so kits stay compatible both ways. New in 4.0:

| Key | What it does |
|-----|--------------|
| `bankPads` | Pad banks B–D (pads 16–63, 64 pads in all). `pads` still holds bank A, so older Tapko opens bank A. |
| `playMode` | `"oneShot"`, `"hold"` (Play While Held), `"loop"`, `"loopHold"` (Loop While Held). |
| `loop` | Loop settings: `crossfadeMs`, `quantize` (`"off"`, `"beat"`, `"bar"`, `"loopEnd"` = start when the loop playing in the same group comes round), `syncEnabled`, `beats`, `keepPitch` (time-stretch to the tempo), `startMs` (Loop Start: the part before it plays once). |
| `reverse` | Play the pad backwards. |
| `velocityCurve` | `"linear"`, `"soft"`, `"hard"` or `"fixed"` for incoming MIDI. |
| Function pad `midiNote` / `midiChannel` | A MIDI note that presses the function pad. |
| Action kinds `stopLoops` and `bank` | Stop All Loops; Change Bank (`bankTarget`). |

Also shown differently in 4.0 without a format change: `chokeGroup` is called Choke Group on One Shot pads and Play Group on Loop pads; moved velocity splits are just the layers' own `velocityLow` / `velocityHigh`; a silent pad writes `volume: 0`. The spec's "Format Changes by Version" section lists every change since 2.7, including Sound FX (`soundFX`, 2.9 / 3.0) and multi-action function pads.

## Coming in Tapko 4.1 (not released yet)

Same rules: every key is optional and `version` stays `2`; older Tapko plays the kit without the new effects and skips the new actions.

| Key | What it does |
|-----|--------------|
| `outputFX` | Output FX on everything leaving Main: `filter`, `crush`, `tape`, `room` and `compressor` (Glue) sections, a master `enabled`, and `stutterBeats` / `tapeStopBeats` for the Glitch host parameters. |
| `outputFXPresetID` / `outputFXPresetName` | The Output FX preset the settings came from. |
| `soundFX.bass` | Per-pad bass shaper: `subDB`, `lowDB`, `tuneHz`, `tail`. |
| Action kinds `outputFX` and `glitch` | Switch Output FX sections (`outputSections`); Stutter or Tape Stop the output (`glitchMode`, `glitchBeats`). `"bass"` is also allowed in a `soundFX` action's `effects`. |

4.1 also tightens import: sample filenames must be plain file names, an archive may list at most 20,000 entries and unpack to at most 1 GB, and declared sizes must match. See the spec's ZIP Archive Requirements.

## Keeping this repo current

The specification is maintained with the Tapko app and copied here. Don't edit `TAPKOKIT_FORMAT.md` or `TAPKOKIT_FORMAT.html` by hand; from a Tapko checkout run:

```sh
scripts/sync-from-tapko.sh /path/to/Tapko
```

The only change it makes on the way is turning a link to an unpublished server document into plain text.

Last synced from Tapko alpha (4.1.0 in development, afdfdc5) on 2026-12-25.
