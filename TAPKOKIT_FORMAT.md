# .tapkokit File Format Specification

Version: 1.5

A web page version with a short overview, `TAPKOKIT_FORMAT.html`, is generated from this file by `python3 scripts/make-tapkokit-html.py`; rerun it after editing. Tapko bundles it so users can save it from Support → Kits & Media → Kit File Specification.

## Overview

A `.tapkokit` file is a standard **ZIP archive** (using either Store or Deflate compression) containing a drum kit definition and its associated audio samples. The file extension is `.tapkokit` but the binary format is a valid ZIP file that can be opened with any ZIP-compatible tool.

## Archive Structure

Since 4.1 Tapko's export puts only the samples the kit uses (every pad of every bank, velocity layers, round robin samples and single versions; names compared case-insensitively) into `Samples/`; other files in the kit's folder (Render Pad or slice leftovers, replaced samples) stay on the device. If kit.json can't be read, every sample is exported as before.

### Standard Layout (Recommended)

```
MyKit.tapkokit (ZIP)
├── kit.json            ← Kit definition (required)
└── Samples/            ← Sample audio files
    ├── kick.wav
    ├── snare.wav
    ├── hihat_closed.wav
    └── ...
```

### Flat Layout (Also Accepted)

```
MyKit.tapkokit (ZIP)
├── kit.json            ← Kit definition (required)
├── kick.wav            ← Samples alongside kit.json
├── snare.wav
└── ...
```

### Wrapped Layout (Also Accepted)

Some ZIP tools add a root directory wrapper. The importer searches one level deep for `kit.json`:

```
MyKit.tapkokit (ZIP)
└── MyKit/
    ├── kit.json
    └── Samples/
        ├── kick.wav
        └── ...
```

## kit.json Schema

The `kit.json` file defines the kit metadata and its pads: bank A (16 pads) under `pads` and, since 4.0, banks B–D (48 more, 64 in all) under `bankPads`.

### Top-Level Object

All top-level fields are safe to omit on import — the importer uses `decodeIfPresent` with sensible defaults for every field, and derives missing values from the file itself where possible (see [Backward Compatibility on Import](#backward-compatibility-on-import) below).

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `name` | string | No\* | derived from filename | Display name of the kit. When missing/empty on import, Tapko uses the `.tapkokit` filename (without extension). |
| `version` | integer | No | `1` | Schema version. Missing = `1` (legacy, pre-2.7). Current Tapko writes `2` (every field added since version 1 is optional/backward-compatible, so `2` decodes fine on any Tapko that already understands version 1's shape — the bump exists purely so an older Tapko install correctly refuses a kit it can't fully represent). Values `> 2` are rejected as unsupported. |
| `createdAt` | string | No | current date | ISO 8601 date (e.g., `"2026-03-25T00:00:00Z"`). Missing = the import time. |
| `pads` | array | No | 16 empty GM-mapped pads | Bank A: up to 16 pad objects (indices 0–15). Fewer than 16 → missing indices are filled with empty GM-mapped pads. Duplicate or out-of-range indices take the first free slot (bank A first) rather than being dropped. |
| `bankPads` | array | No | absent | Pad banks B–D (since 4.0): the pad objects with indices 16–63 (B = 16–31, C = 32–47, D = 48–63). Written only when at least one of those pads differs from an empty bank pad, and then all 48 are written; missing indices are filled with empty bank pads (name `"B1"`…`"D16"`, MIDI note 60 + index − 16, so B = 60–75, C = 76–91, D = 92–107). Older Tapko versions ignore the key, so they open the kit with bank A only (and drop banks B–D if they save it). `version` stays `2`. |
| `reverbEnabled` | boolean | No | `true` | Global reverb on/off toggle. `true` = enabled, `false` = bypassed. |
| `reverbRoomSize` | float | No | `0.5` | Room size (0.0–1.0) of the original built-in reverb (before Tapko Space). Kept as it was: played by older Tapko versions, and used to derive the Tapko Space reverb settings when a kit has none. |
| `reverbDecay` | float | No | `0.5` | Decay (0.0–1.0) of the original built-in reverb; see `reverbRoomSize`. |
| `reverbWetLevel` | float | No | `1.0` | Global reverb return level: 0.0–1.0. Scales the wet reverb signal before it's summed into the main bus, independent of room size/decay (which shape tone/length, not output level). |
| `delayEnabled` | boolean | No | `false` | Global delay/echo on/off toggle. `true` = enabled, `false` = bypassed. Opt-in, unlike reverb which defaults on. |
| `delayTimeMs` | float | No | `350.0` | Delay time in milliseconds: 1.0–2000.0. Free-running time, used unless `delaySyncEnabled` is on and the host reports a tempo. |
| `delaySyncEnabled` | boolean | No | `false` | Lock the delay time to `delaySyncDivision` at the host's tempo. When the host reports no tempo (e.g. the standalone app), `delayTimeMs` is used. Missing = `false` (a kit from before tempo sync, which always ran free); kits created since 2.8.0 write `true` (they start on the "Eighth Echo" delay preset: synced 1/8). |
| `delaySyncDivision` | string | No | `"1/8"` | Note length for the synced delay: `"1/2"`, `"1/4"`, `"1/8"`, `"1/16"` or `"1/32"`, optionally followed by `D` (dotted, e.g. `"1/8D"`) or `T` (triplet, e.g. `"1/16T"`). Synced times are capped as described under Tapko Space settings below. An unrecognized value falls back to `"1/8"`. |
| `delayFeedback` | float | No | `0.35` | Delay repeat decay: 0.0–0.95. |
| `delayDamping` | float | No | `0.3` | High-frequency loss per repeat (0.0–1.0) of the original built-in delay; kept like `reverbRoomSize`. The Tapko Space delay uses `delayColor`. |
| `delayWetLevel` | float | No | `1.0` | Global delay return level: 0.0–1.0. Scales the wet delay signal before it's summed into the main bus, independent of time/feedback/color. |
| `reverbType` | string | No | `"hall"` | Tapko Space reverb type: `"room"`, `"plate"`, `"hall"` or `"cosmos"`. An unrecognized value falls back to `"hall"`. |
| `reverbSpace` | float | No | derived | Reverb network size: 0.0–1.0. |
| `reverbDecaySeconds` | float | No | derived | Reverb decay time (RT60) in seconds: 0.2–20. |
| `reverbPredelayMs` | float | No | `0` | Silence before the reverb starts, in ms: 0–150. |
| `reverbColor` | float | No | derived | Reverb tone: 0.0 (dark) to 1.0 (bright). |
| `reverbClarity` | float | No | `0` | Reverb clarity: 0.0–1.0. Wet high-pass, extra pre-delay, fewer early reflections, and ducking under each hit. |
| `reverbModulation` | float | No | `0.5` | Reverb modulation depth: 0.0–1.0 (0.5 = the type's native depth). |
| `reverbLevelTrimDB` | float | No | derived | Reverb output trim in dB: −24 to +6. Not shown in the app; set when an older kit is converted so it keeps its loudness. |
| `delayCharacter` | string | No | `"clean"` | Tapko Space delay character: `"clean"`, `"warm"`, `"diffuse"` or `"reverse"`. An unrecognized value falls back to `"clean"`. |
| `delayColor` | float | No | derived | Delay tone, applied on every pass: 0.0 (dark) to 1.0 (bright). |
| `delayWidth` | float | No | `0` | Delay stereo width: 0.0 mono, 0.5 stereo, above 0.5 toward ping-pong. |
| `delayClarity` | float | No | `0` | Delay clarity: 0.0–1.0. Wet high-pass and ducking under each hit. |
| `delayLevelTrimDB` | float | No | `0.8` | Delay output trim in dB: −24 to +6; see `reverbLevelTrimDB`. |
| `reverbPresetID` / `reverbPresetName` | string | No | `null` | The reverb preset these settings were set from or saved as (`factory.reverb.*` for factory presets, otherwise an id from the user's preset library). The settings above always hold the full sound; this only lets Tapko show the preset and offer to save it into a library that doesn't have it. |
| `delayPresetID` / `delayPresetName` | string | No | `null` | Same, for the delay. |
| `outputFXPresetID` / `outputFXPresetName` | string | No | `null` | Since 4.1. Same, for `outputFX` (`factory.outputFX.*` for factory presets). Older Tapko versions ignore them. |
| `delayToReverb` | float | No | `0` | How much of the delay's output (before `delayWetLevel`) feeds the reverb, 0.0–1.0, so the echoes get reverb too. Only while the reverb is enabled. |
| `mainVolume` | float | No | `1.0` | Global kit output volume: 0.0–2.0 (1.0 = unity). |
| `functionPadsEnabled` | boolean | No | `false` | Enables the optional 4-pad function strip around the main grid. |
| `functionPadPlacement` | string | No | `"bottom"` | Function strip placement: `"top"`, `"bottom"`, `"left"`, or `"right"`. |
| `functionPads` | array | No | `[]` (normalized to 4) | Function pad definitions. Tapko always normalizes this to exactly 4 pads (`F1`...`F4`). Since 2.9 each pad holds a mode and a list of actions (see FunctionPad Object). |
| `volumeNudgeEnabled` | boolean | No | `false` | When `true`, the pad volume swipe applies a single fixed dB step per swipe to the swiped pad's own current volume, instead of scaling it continuously. Other pads are not affected. |
| `volumeNudgeIntervalDB` | float | No | `2.0` | dB step used per swipe when `volumeNudgeEnabled` is `true`. Range 0.1–12.0. |
| `velocityCurve` | string | No | absent | Since 4.0. How incoming MIDI velocity is shaped before it picks a velocity layer and sets the level: `"linear"` (as played), `"soft"` (light hits louder, 127·√(v/127)), `"hard"` (needs harder hits, 127·(v/127)²) or `"fixed"` (every MIDI hit at 127; shown as "Full"). Only external MIDI (controller, e-drums, host) is shaped; on-screen taps and the sequencer are not. Absent, `null`, `"linear"` or an unknown value = linear. Not written when linear. Older Tapko versions ignore it. |
| `outputFX` | object | No | absent | Since 4.1. Output FX on everything leaving Main (after the reverb and delay returns, before Main Volume); see OutputFX Object. Not written when the master and every section are off and the other values are defaults. Older Tapko versions ignore it. |
| `category` | string | No | `null` | Since 2.9.0. The category the kit is listed under in the kit list, e.g. `"Acoustic"`. Free text, trimmed, at most 40 characters, matched case-insensitively. Missing, `null` or blank = Uncategorized. Not written when Uncategorized. Older Tapko versions ignore it (and drop it if they save the kit). |

**Tapko Space settings.** The reverb and delay sends run through the Tapko Space engine. A kit without the Space fields (made before Tapko Space) gets them derived from its original settings on load, so it sounds as it did: Hall, `reverbSpace` 0.42, `reverbDecaySeconds` and `reverbColor` from `reverbRoomSize`/`reverbDecay`, a `reverbLevelTrimDB` that keeps its loudness, no pre-delay, Clarity 0; a Clean delay, Width 0, Clarity 0, `delayColor` from `delayDamping`. The formulas are the `TapkoLegacy*` and `TapkoSpaceDelayColorFromDamping` functions in `DSPKernelWrapper.cpp`. "derived" defaults are those conversions of the original defaults (`reverbRoomSize`/`reverbDecay` 0.5, `delayDamping` 0.3). Synced delay times are capped at 2000 ms unless the division is one the engine syncs to natively (1/32, 1/16, 1/16D, 1/8, 1/8D, 1/4, 1/4D, 1/2).

### Pad Object

**Every pad field is optional on import.** The importer uses `decodeIfPresent` with the listed default for every field, so kit JSON files from older versions (or third-party tools) that don't include newer fields like `reverbSend`, `fadeOut`, `sampleMode`, `outputBus`, etc. will import correctly with sensible defaults. Even the historically-required identity fields (`index`, `name`, `midiNote`, `chokeGroup`, `volume`) fall back to defaults.

Empty strings (`""`) in `sampleFilename` are treated identically to `null` — that is, "no sample loaded" — so kits produced by legacy exporters that wrote `""` instead of `null` import correctly.

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `index` | integer | No | position in the array | Pad index: 0–15 in `pads` (bank A), 16–63 in `bankPads` (banks B–D, since 4.0). When missing, the importer uses the array position. Duplicate indices keep the first occurrence. Indices follow grid positions: dragging a pad onto another in edit mode (since 4.0) swaps the two whole pad objects and gives each the other's `index`. |
| `name` | string | No | `"Pad {n+1}"` | Display name (e.g., "Kick", "Snare"). Empty bank B–D pads are named `"B1"`…`"D16"`. |
| `midiNote` | integer | No | GM default for the pad index | MIDI note number, 0–127. Missing → GM default (36, 38, 42, 46, 41, 43, 45, 47, 48, 50, 49, 51, 39, 54, 56, 37); banks B–D: 60 + index − 16 (see Default MIDI Note Mapping). |
| `midiChannel` | integer | No | `0` | Per-pad MIDI channel. `0` = omni, `1`–`16` = explicit channel. |
| `chokeGroup` | integer | No | `0` | Choke group: 0 = none, 1–8 = choke group ID. Shown as **Choke Group** on One Shot pads and **Play Group** on Loop pads in the app since 4.0 (the key is unchanged) |
| `volumeDB` | float | No | `0` | Pad volume in dB — the *audible* gain applied by the DSP kernel. `0 dB` = unity, `-18 dB` = user-facing minimum, `+18 dB` = user-facing maximum. Omitted for a silent pad (`volume` `0`, "Off" at the bottom of the swipe since 4.0), since JSON has no −∞; the decoder then uses `volume`. Because the DSP cubes the linear multiplier internally, the conversion is `dB = 60 · log₁₀(volume)` (equivalently `volume = 10^(dB/60)`). **Authoritative** when both `volumeDB` and `volume` are present. This is the value shown on the pad UI. |
| `volume` | float | No | `1.0` | Legacy linear volume multiplier (input to a cubic taper — the applied gain is `volume³`). Kept for backward compatibility. Only used when `volumeDB` is absent (older kits). New kits written by Tapko include both fields — `volumeDB` for readability and `volume` so older Tapko builds keep working. The ±18 dB user range corresponds to roughly `0.5` … `2.0` linear. |
| `sampleFilename` | string or null | No | `null` | Filename of the sample in `Samples/`. `null` or `""` = empty pad. |
| `singleVersions` | array or null | No | `null` | Optional single-sample version slots. Each slot stores its own sample and edit settings. |
| `activeSingleVersion` | integer | No | `0` | Active single-sample version slot index. |
| `eqLow` | float | No | `0` | Low shelf EQ gain in dB (-12 to +12). Frequency set by `eqLowFreq`. |
| `eqMid` | float | No | `0` | Mid peak EQ gain in dB (-12 to +12). Frequency set by `eqMidFreq`. |
| `eqHigh` | float | No | `0` | High shelf EQ gain in dB (-12 to +12). Frequency set by `eqHighFreq`. |
| `eqLowFreq` | float | No | `200` | Low shelf corner frequency in Hz. Range: 40–1000. |
| `eqMidFreq` | float | No | `1000` | Mid peak center frequency in Hz. Range: 200–8000. |
| `eqHighFreq` | float | No | `5000` | High shelf corner frequency in Hz. Range: 1000–18000. |
| `pan` | float | No | `0` | Stereo pan: -1.0 (left) to +1.0 (right). 0.0 = center. |
| `reverbSend` | float | No | `0` | Reverb send level: 0.0 (dry) to 1.0 (full send). |
| `dryLevel` | float | No | `1.0` | Scales this pad's dry contribution to the Main bus, independent of `reverbSend`. `1.0` = full dry (pre-2.7 behavior — every pad always heard at full dry volume regardless of send amount). Lower to make a pad "full wet on send" instead of always summing 100% dry + reverb. |
| `delaySend` | float | No | `0` | Delay/echo send level: 0.0 (none) to 1.0 (full send). Independent of `reverbSend` — a pad can feed both, either, or neither send bus. |
| `playbackRate` | float | No | `1.0` | Varispeed playback rate: 0.5–2.0. Pitch and duration change together, like a turntable's speed — not independent pitch/time-stretch. |
| `outputBus` | integer | No | `0` | Output bus assignment: 0 = Main, 1–8 = Aux bus. For multi-output hosts. A pad with `outputBus > 0` is isolated to that Aux bus and does not sound on Main. |
| `trimStart` | integer or null | No | `null` | Trim start frame offset (single-sample mode; in the sample file's own frames, see Trim Points). `null` = beginning. |
| `trimEnd` | integer or null | No | `null` | Trim end frame offset (single-sample mode; file frames). `null` = full length. |
| `fadeOut` | float | No | `10.0` | Envelope release/fade out time in milliseconds. Range: 1–2000. |
| `startDelay` | float | No | `0` | Pre-trigger silence in milliseconds. Range: 0–500. |
| `attackMs` | float | No | `3.0` | Envelope attack time in milliseconds. Range: 1–200. |
| `gain` | float | No | `0` | Per-pad gain in dB. Range: -24 to +24. 0 = unity. |
| `randomVelocityEnabled` | boolean | No | `false` | If `true`, incoming note velocity is overridden by randomized velocity around `randomVelocityBase`. |
| `randomVelocityBase` | integer | No | `100` | Base velocity used for override/randomization. Range: 1–127. |
| `randomVelocityRange` | integer | No | `0` | Random spread applied as ±N around base velocity. Range: 0–126. |
| `muted` | boolean | No | `false` | When `true`, the pad is muted — noteOn is suppressed and no audio is produced. |
| `allowOverlappingRetrigger` | boolean | No | `false` | When `true`, retriggering this pad while a previous hit is still playing lets both voices overlap/ring out. When `false` (default), a new hit force-releases the previous hit using the pad's `fadeOut` time — matching original behavior. |
| `soundFX` | object | No | absent | Per-pad sound effects (since 2.9.0). See PadSoundFX below. Absent = every effect off (how every kit before 2.9.0 plays). |
| `reverse` | boolean | No | `false` | Since 4.0. Plays every sample of the pad (single, velocity layers, round robin, layered) backwards. Trim points stay in the file's forward orientation: the trimmed region plays from its end to its start. Pad-level (not per single-version slot). Only written when `true`; older Tapko versions ignore it and play the pad forwards. |
| `playMode` | string | No | `"oneShot"` | How the pad plays (since 4.0): `"oneShot"` (plays to the end, note-off ignored), `"hold"` (plays while held / until note-off), `"loop"` (loops the trim region; the next hit stops it), `"loopHold"` (loops while held). Written only when not `"oneShot"`. An unknown value decodes as `"oneShot"`. Pad-level, not per single-version slot. Older Tapko ignores it and plays the pad one-shot. |
| `loop` | object | No | absent | Loop settings (since 4.0), used in the two loop modes, written only when they differ from the defaults: `crossfadeMs` 0–100 (default 5, smooths the seam), `quantize` `"off"`/`"beat"`/`"bar"`/`"loopEnd"` (default `"off"`; the start waits for the next beat/bar of the host clock, or the sequencer's while it plays; `"loopEnd"` (since 4.0) waits for the loop playing in the pad's choke group to finish its pass and takes over there, at once without one; unknown → `"off"`, so older Tapko starts a `"loopEnd"` loop at once), `syncEnabled` (default `false`; fit the loop to the tempo by varispeed, pitch moves with it), `beats` (loop length in quarter-note beats, absent = Auto, guessed from the length; the editor offers 1–64, values above 256 are clamped, 0 or less reads as Auto), `keepPitch` (default `false`, written only when `true`; with sync on, time-stretch to the tempo so the pitch stays, and the pad's pitch transposes), `startMs` (since 4.0, default 0, written only when above 0; the loop repeats from this many ms into the trim region, in playing direction, so a reversed pad counts from the end; the part before it plays once as an intro; tempo sync and Auto length use the part after it; at least 64 frames always loop). Out-of-range values are clamped. Older Tapko ignores `startMs` and loops the whole region. |
| `sampleMode` | string | No | `"single"` | `"single"`, `"velocityLayers"`, `"roundRobin"`, or `"layered"`. |
| `layers` | array or null | No | `null` | Velocity layers array. See VelocityLayer below. |
| `roundRobinMode` | string | No | `"sequential"` | `"sequential"` or `"random"`. Only used when sampleMode is `"roundRobin"`. |
| `roundRobinSamples` | array or null | No | `null` | Shared sample-slot array used by both `"roundRobin"` and `"layered"` modes. See RoundRobinSample below. |

### SingleSampleVersion Object (Optional)

When `singleVersions` is present, each entry represents one single-sample slot (up to 5 total).

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `subName` | string or null | No | User-defined short label for this version slot (shown on pad UI). |
| `sampleFilename` | string or null | No | Sample filename for this slot. `null` = empty slot. |
| `trimStart` | integer or null | No | Trim start frame offset (in the sample file's own frames, see Trim Points) for this slot. |
| `trimEnd` | integer or null | No | Trim end frame offset (file frames) for this slot. |
| `volume` | float or null | No | Per-slot volume override. |
| `eqLow` / `eqMid` / `eqHigh` | float or null | No | Per-slot EQ gain overrides. |
| `eqLowFreq` / `eqMidFreq` / `eqHighFreq` | float or null | No | Per-slot EQ frequency overrides. |
| `pan` | float or null | No | Per-slot pan override. |
| `reverbSend` | float or null | No | Per-slot reverb send override. |
| `dryLevel` | float or null | No | Per-slot dry level override. |
| `delaySend` | float or null | No | Per-slot delay send override. |
| `playbackRate` | float or null | No | Per-slot varispeed pitch/rate override. |
| `fadeOut` | float or null | No | Per-slot fade out override. |
| `outputBus` | integer or null | No | Per-slot output bus override. |
| `startDelay` | float or null | No | Per-slot start delay override. |
| `attackMs` | float or null | No | Per-slot attack override. |
| `gain` | float or null | No | Per-slot gain override. |
| `randomVelocityEnabled` | boolean or null | No | Per-slot random velocity override. |
| `randomVelocityBase` | integer or null | No | Per-slot random velocity base. |
| `randomVelocityRange` | integer or null | No | Per-slot random velocity range. |
| `midiChannel` | integer or null | No | Per-slot MIDI channel override. |
| `muted` | boolean or null | No | Per-slot mute override. |
| `allowOverlappingRetrigger` | boolean or null | No | Per-slot overlapping-retrigger override. |
| `soundFX` | object or null | No | Per-slot sound effects (same shape as the pad's `soundFX`). |

### PadSoundFX Object (Optional, since 2.9.0)

Written only when at least one value differs from the defaults. Every sub-object and field is optional: a missing one takes its default, an unknown `mode` falls back to the default mode, and out-of-range numbers are clamped — so partial or newer files still import. Settings of an effect with `enabled: false` are kept. Older Tapko versions ignore the whole object (and play the pad without effects).

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `transient.enabled` | boolean | `false` | Transient shaper on. |
| `transient.attack` | float | `0` | -1 (soften) … +1 (accent) the onset. |
| `transient.sustain` | float | `0` | -1 (tighten) … +1 (lengthen) the decay. |
| `saturation.enabled` | boolean | `false` | Saturation on. |
| `saturation.mode` | string | `"warm"` | `"warm"`, `"tube"` (asymmetric, DC-blocked) or `"hard"` (soft-knee clip). |
| `saturation.driveDB` | float | `6` | 0–36 dB. |
| `saturation.mix` | float | `1` | 0–1 dry/wet. |
| `saturation.outputDB` | float | `0` | -12…+12 dB. |
| `bitcrusher.enabled` | boolean | `false` | Bitcrusher on. |
| `bitcrusher.bits` | float | `12` | 2–24 bits (24 = no bit reduction). |
| `bitcrusher.downsample` | float | `1` | 1–32: hold each sample this many frames (1 = no rate reduction). |
| `bitcrusher.mix` | float | `1` | 0–1 dry/wet. |
| `filter.enabled` | boolean | `false` | Resonant filter on. |
| `filter.mode` | string | `"lowPass"` | `"lowPass"`, `"highPass"` or `"bandPass"` (12 dB/oct). |
| `filter.cutoffHz` | float | `2000` | 20–20000 Hz. |
| `filter.resonance` | float | `0.707` | Q, 0.5–12. |
| `filter.envAmount` | float | `0` | Octaves the cutoff jumps on each hit, -6…+6 (0 = no sweep). |
| `filter.envDecayMs` | float | `200` | 5–2000 ms for the sweep to fall back. |
| `pitchEnvelope.enabled` | boolean | `false` | Pitch envelope on. |
| `pitchEnvelope.amountSemitones` | float | `12` | Each hit starts this many semitones away from the pad's pitch, -24…+24. |
| `pitchEnvelope.decayMs` | float | `80` | 1–2000 ms to glide back to the pad's pitch. |
| `bass.enabled` | boolean | `false` | Bass shaper on (since 4.1). The last stage of the pad's effects, after the filter. |
| `bass.subDB` | float | `3` | -12…+12 dB: low shelf for the sub, its corner at 1.3 × `tuneHz`. |
| `bass.lowDB` | float | `0` | -12…+12 dB: bell (Q 1) on the low bass / body at 2.2 × `tuneHz`. |
| `bass.tuneHz` | float | `55` | 30–120 Hz: the kick's fundamental, which places both bands. |
| `bass.tail` | float | `0` | -1…+1: how long the sub rings after each hit. Below 0 the sub is pulled down (up to -30 dB) after a short hold, sooner the lower; above 0 it is lifted (up to +9 dB) after 30 ms. 0 = as played. |

Tapko writes every sub-object except `bass`, which it writes only when it differs from its defaults (so pads without it keep the shape older Tapko wrote); a hand-written kit can leave out the ones it doesn't use:

```json
"soundFX": {
  "saturation": { "enabled": true, "mode": "tube", "driveDB": 12, "mix": 0.7, "outputDB": -2 },
  "filter": { "enabled": true, "mode": "lowPass", "cutoffHz": 900, "resonance": 3, "envAmount": 2.5, "envDecayMs": 150 },
  "pitchEnvelope": { "enabled": true, "amountSemitones": 12, "decayMs": 60 },
  "bass": { "enabled": true, "subDB": 4, "lowDB": -2, "tuneHz": 50, "tail": -0.3 }
}
```

### VelocityLayer Object (Optional)

When the `layers` array is present and non-empty, the pad uses velocity-sensitive sample selection. Each layer maps a MIDI velocity range to a different sample. Velocity also scales the selected layer's volume (velocity / 127), the same as for single-sample and round-robin pads.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `sampleFilename` | string or null | Yes | Sample filename. `null` = empty slot. |
| `velocityLow` | integer | Yes | Low end of velocity range, 1–127 inclusive |
| `velocityHigh` | integer | Yes | High end of velocity range, 1–127 inclusive |
| `trimStart` | integer or null | No | Trim start frame offset (in the sample file's own frames, see Trim Points) for this layer. `null` = beginning. |
| `trimEnd` | integer or null | No | Trim end frame offset (file frames) for this layer. `null` = full length. |
| `fadeOut` | float or null | No | Per-layer fade out in ms. `null` = use pad's `fadeOut` value. |
| `startDelay` | float or null | No | Per-layer start delay in ms. `null` = use pad's `startDelay` value. |
| `attackMs` | float or null | No | Per-layer attack in ms. `null` = use pad's `attackMs` value. |
| `gain` | float or null | No | Per-layer gain in dB. `null` = use pad's `gain` value. |
| `pan` | float or null | No | Per-layer pan, -1.0 (left) to +1.0 (right). `null` = use pad's `pan` value. |

**Rules for velocity layers:**
- Maximum 5 layers per pad
- Velocity ranges should be contiguous and cover 1–127 with no gaps
- `velocityLow` must be ≤ `velocityHigh`
- Ranges don't have to be even: since 4.0 the pad editor's Velocity Splits bar lets the user move the split points, and writes them into the layers' own `velocityLow`/`velocityHigh` (no new key; every Tapko version plays them the same)
- Layers without a sample don't play: the filled layers stretch over them (each gap is split at the midpoint between the neighbouring filled layers' stored ranges), the first filled layer starts at 1 and the last ends at 127
- When `layers` is absent or `null`, the pad uses `sampleFilename` as a single sample for all velocities

**Rules for singleVersions:**
- Maximum 5 slots per pad
- `subName` is preserved on import/export and is optional
- Each `sampleFilename` referenced by a slot must exist in the archive (in `Samples/` or flat layout)
- If `subName` is omitted/empty, Tapko may display an auto label (`V1`...`V5`) in the UI without changing schema requirements

### FunctionPad Object (Optional)

When `functionPads` is present, each entry defines one function-strip pad. Tapko stores exactly 4 slots and normalizes missing or extra entries.

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `index` | integer | No | `0` | Slot, 0–3 (`F1`…`F4`). |
| `name` | string | No | `"F1"`...`"F4"` | Display label shown on the function pad. |
| `color` | string | No | `"blue"` | `"blue"`, `"teal"`, `"orange"`, `"green"`, `"red"`, `"yellow"`. An unknown value reads as `"blue"`. |
| `mode` | string | No | see notes | Since 2.9: `"toggle"` (a press switches the actions between on and off) or `"hold"` (on while held, off on release). |
| `actions` | array | No | see notes | Since 2.9: up to 8 `FunctionPadAction` objects, run in order. |
| `midiNote` | integer | No | absent | Since 4.0. MIDI note (0–127) that presses this function pad (note-on) and releases it (note-off). Only while `functionPadsEnabled` is `true`; that note then no longer plays a pad (on `midiChannel`). Absent = no note; out of range reads as absent. Not written when absent. Older Tapko versions ignore it. |
| `midiChannel` | integer | No | `0` | Since 4.0. Channel for `midiNote`: `0` = any, `1`–`16`. Written only with a `midiNote` and when not `0`. Out of range is clamped. |
| `actionType` | string | No | `"none"` | Pre-2.9 single action: `"none"`, `"loadKit"`, `"sendCC"`. Only read when `actions` is absent. |
| `actionConfig` | object | No | see below | Payload for `actionType`. |

**Compatibility.** A pad without `actions` is a pre-2.9 pad: its `actionType`/`actionConfig` become a one-item `actions` list and `mode` defaults to `"hold"` (a Send CC pad sends its press value on touch down and its release value on touch up, as before). A pad with `actions` and no `mode` is `"toggle"`. Tapko 2.9+ always writes `actions` and `mode`, and also writes `actionType`/`actionConfig` (every field) as a copy of the pad's first `loadKit` or `sendCC` action (or `"none"`), so a pre-2.9 Tapko still performs that one action. `actionType` never holds any other value: a pre-2.9 Tapko fails to read a kit with an unknown one.

### FunctionPadActionConfig Object (Optional)

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `targetKitName` | string or null | No | `null` | Kit name to load when `actionType` is `"loadKit"`. |
| `ccChannel` | integer | No | `1` | MIDI CC channel for `sendCC`. Range: 1–16. |
| `ccNumber` | integer | No | `1` | MIDI CC number for `sendCC`. Range: 0–127. |
| `ccPressValue` | integer | No | `127` | Value sent on touch down. Range: 0–127. |
| `ccReleaseValue` | integer | No | `0` | Value sent on touch up. Range: 0–127. |

### OutputFX Object (Optional, since 4.1)

Every field is optional; a missing or wrongly typed field takes its default and out-of-range values are clamped, so the kit always loads.

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `enabled` | boolean | `false` | Master switch, off by default. Each section also has its own `enabled`. (Alpha builds of 4.1 before 2026-12-25 defaulted to `true`; they always wrote the field.) |
| `filter` | object | | `enabled` (`false`), `position` −1…1 (`0`; left of 0 = low-pass closing towards 60 Hz, right = high-pass opening up to 8 kHz, 0 = open), `resonance` 0…1 (`0.3`) |
| `crush` | object | | `enabled` (`false`), `bits` 4…16 (`12`), `rate` 1…16 (`1`, sample-and-hold period), `mix` 0…1 (`1`) |
| `tape` | object | | `enabled` (`false`), `wow` 0…1 (`0.2`), `flutter` 0…1 (`0.1`), `driveDB` 0…24 (`3`), `toneHz` 2000…20000 (`12000`), `hiss` 0…1 (`0`). Delays the output about 4 ms while on |
| `room` | object | | `enabled` (`false`), `size` 0…1 (`0.3`), `decaySeconds` 0.2…1.5 (`0.6`), `tone` 0…1 (`0.5`), `mix` 0…0.4 (`0.12`) |
| `compressor` | object | | "Glue" in the UI. `enabled` (`false`), `amount` 0…1 (`0.4`), `attackMs` 1…30 (`10`), `releaseMs` 0 = Auto or 50…1200 (`0`), `mix` 0…1 (`1`) |
| `stutterBeats` | float | `0.25` | Length (beats) the host's Glitch Stutter parameter plays: 1, 0.5, 0.25 or 0.125 (others snap to the nearest) |
| `tapeStopBeats` | float | `2` | Length (beats) the host's Glitch Tape Stop parameter plays: 0.5, 1, 2 or 4 |

### FunctionPadAction Object (Optional, 2.9+)

Every action has an on state and an off state; `mode` decides when each is applied. Only the fields the `kind` uses are written; missing fields take their defaults. An action with a missing or unknown `kind` (from a newer Tapko) is skipped.

| `kind` | Fields | On | Off |
|--------|--------|----|-----|
| `"padSend"` | `bus` (`"reverb"`/`"delay"`, default `"delay"`), `pads`, `onValue` (0–1, default 0.5), `offValue` (0–1, default 0) | the pads' reverb/delay send = `onValue` | = `offValue` |
| `"soundFX"` | `pads`, `effects` (any of `"pitch"`, `"shape"`, `"drive"`, `"crush"`, `"filter"`, and since 4.1 `"bass"`; older Tapko drops effects it doesn't know) | those Sound FX on for the pads | off |
| `"mute"` | `pads` | pads muted | unmuted |
| `"effectBus"` | `bus` (default `"reverb"`) | kit reverb/delay on (`reverbEnabled`/`delayEnabled`) | off |
| `"playPads"` | `pads`, `velocity` (1–127, default 100) | plays the pads, on every press | — |
| `"sendCC"` | `ccChannel`, `ccNumber`, `ccPressValue`, `ccReleaseValue` (as in `actionConfig`) | sends `ccPressValue` | sends `ccReleaseValue` |
| `"loadKit"` | `targetKitName` | loads the kit, on every press, after the other actions | — |
| `"sequencer"` | `sequencer` object (see below) | direct playback/enable state or a press-only pattern/fill command | playback stops / sequencer disables for stateful commands; press-only commands ignore release |
| `"stopLoops"` | — (since 4.0) | stops every loop pad that is playing, waiting for its beat/bar, or parked for the host's start, on every press | — |
| `"bank"` | `bankTarget`: `"next"`, `"previous"`, `"a"`, `"b"`, `"c"`, `"d"` (since 4.0; missing or unknown = `"next"`) | changes the pad bank on screen (next/previous wrap D↔A); view-only, nothing in the kit changes | Hold mode with a fixed bank: back to the bank that was on screen at the press (if it's still showing); otherwise — |
| `"outputFX"` | `outputSections`: any of `"filter"`, `"crush"`, `"tape"`, `"room"`, `"compressor"` (since 4.1; unknown names are dropped) | those Output FX sections on, and `outputFX.enabled` on | those sections off |
| `"glitch"` | `glitchMode` `"stutter"`/`"tapeStop"` (unknown = `"stutter"`), `glitchBeats` (Stutter 1, 0.5, 0.25, 0.125; Tape Stop 0.5, 1, 2, 4; others snap) (since 4.1) | starts the glitch on the whole output (a Stutter waits for the next line of its length when a clock runs) | stops it (Tape Stop spins back up). Toggle mode: on/off on alternate presses, remembered until the kit changes |

The optional `sequencer` object contains `command` (`playback`, `start`, `stop`,
`pattern`, `fill`, `cancelFill`, `nextPattern`, `enabled`), `pattern` (0…2,
default 0), `grooveSlot` (null = selected groove, or 0…7) and `fill` (since 3.0;
missing/null or 1 = Fill 1, 2 = Fill 2, written only for Fill 2). `grooveSlot` is
used only by `pattern`, `fill` only by the `fill` command; a build without two fill
slots ignores `fill` and plays Fill 1. `playback` and `enabled` obey Toggle/Hold on/off;
other commands run once per press. Unknown or missing sequencer commands skip
that action safely. Older builds skip the new `kind`; the legacy `actionType`
continues to be `none` or the first existing Send CC/Load Kit mirror. Kit version
remains 2. This stores references/commands only: groove data and transport state
remain in the separate sequencer document. Example action:

```json
{"kind":"sequencer","sequencer":{"command":"pattern","pattern":1,"grooveSlot":2}}
```

`pads` is a list of pad indices 0–15 (duplicates and out-of-range values are dropped).

```json
{
  "index": 0, "name": "Dub", "color": "orange",
  "actionType": "sendCC",
  "actionConfig": { "ccChannel": 1, "ccNumber": 20, "ccPressValue": 127, "ccReleaseValue": 0 },
  "mode": "toggle",
  "actions": [
    { "kind": "padSend", "bus": "delay", "pads": [1, 2], "onValue": 0.6, "offValue": 0 },
    { "kind": "soundFX", "pads": [0], "effects": ["filter"] },
    { "kind": "sendCC", "ccChannel": 1, "ccNumber": 20, "ccPressValue": 127, "ccReleaseValue": 0 }
  ]
}
```

### Function Pad Notes

- `functionPadsEnabled` controls whether the strip is shown.
- `functionPadPlacement` controls strip side; when enabled, Tapko forces main grid layout to 4x4.
- A pad's on/off is read from the kit (a Toggle pad is lit when all its `padSend`, `soundFX`, `mute` and `effectBus` actions are in their on state), so it stays right after a save or reload. A pad with none of those but a `sendCC` keeps its on/off in memory until the kit changes; it isn't stored. A pad of only `playPads`/`loadKit` has no on/off.
- Function pad actions are real edits: they're saved with the kit like the same change made by hand.
- Missing `targetKitName` or missing target kit is tolerated; Tapko shows a non-blocking warning.
- Unknown function-pad fields are ignored, and missing fields are filled with defaults for backward compatibility.

### Global (Non-kit) Settings

These are app/global preferences and are **not stored in** `kit.json` or `.tapkokit`:

- Sample change on swipe enable/disable
- Sample-change swipe sensitivity
- Pad-adjust swipe sensitivity
- Settings-panel expand/collapse state
- Chromatic MIDI Channels (Beta): pad n (1–16) listens on MIDI channel n and is pitched a semitone per note from C3, overriding each pad's `midiNote`/`midiChannel` while on. The kit's own mapping is left unchanged
- The pad bank on screen (a kit opens on bank A, or the first bank with sounds after an import) and Swipe to Change Bank (since 4.0)
- Moved Pads Keep Their MIDI Note (since 4.0, default on): whether a drag-to-reorder swap carries `midiNote`/`midiChannel` with the pad or leaves them on the grid position. Either way the result is ordinary pad objects; the kit stores no record of the swap
- Quantized Loops Follow Host Start/Stop (since 4.0, hosts only)
- Standalone MIDI input: which sources are on, the input channel and Steady Timing (since 4.0)
- E-Drums (since 4.0, Settings → MIDI, off by default): the hi-hat pedal (CC4) with its closed / half-open / open / pedal notes and pedal chick, and cymbal choke on polyphonic aftertouch. It changes which pad an incoming hi-hat note plays and chokes cymbal pads, but never edits pads or `midiNote`s
- Play in Background, the swipe-mode quick switch and the Sample Editor zoom range
- Program Change Switches Kits (since 4.0, Settings → MIDI, on by default)
- The pad screen transport (Play/Stop) and the sequencer's on/off switch (since 4.0)
- Sample Editor Snap to Hits (since 4.0, off by default, `tapko_sampleEditorSnapToHits`)

### RoundRobinSample Object (Optional)

When `sampleMode` is `"roundRobin"` and `roundRobinSamples` is present, the pad cycles through multiple samples on successive hits.  
When `sampleMode` is `"layered"`, the same `roundRobinSamples` array is used, but all loaded samples trigger together on each hit.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `filename` | string | Yes | Sample filename in `Samples/`. |
| `trimStart` | integer or null | No | Trim start frame offset (in the sample file's own frames, see Trim Points). `null` = beginning. |
| `trimEnd` | integer or null | No | Trim end frame offset (file frames). `null` = full length. |
| `fadeOut` | float or null | No | Per-sample fade out in ms. `null` = use pad's `fadeOut` value. |
| `startDelay` | float or null | No | Per-sample start delay in ms. `null` = use pad's `startDelay` value. |
| `attackMs` | float or null | No | Per-sample attack in ms. `null` = use pad's `attackMs` value. |
| `gain` | float or null | No | Per-sample gain in dB. `null` = use pad's `gain` value. |
| `pan` | float or null | No | Per-sample pan, -1.0 (left) to +1.0 (right). `null` = use pad's `pan` value. |

**Rules for round robin:**
- Maximum 5 samples per pad
- A single loaded round-robin sample is valid and will play normally
- Empty slots are skipped during cycling
- `roundRobinMode` controls cycling: `"sequential"` (1→2→3→1...) or `"random"`
- Round robin position resets on kit switch

**Rules for layered mode:**
- Maximum 5 samples per pad (via `roundRobinSamples`)
- All loaded samples in `roundRobinSamples` trigger simultaneously
- Per-sample trim and fade settings are respected

### Example kit.json

```json
{
  "name": "My Drum Kit",
  "version": 2,
  "createdAt": "2026-03-25T12:00:00Z",
  "reverbEnabled": true,
  "reverbRoomSize": 0.4,
  "reverbDecay": 0.3,
  "reverbWetLevel": 0.8,
  "delayEnabled": true,
  "delayTimeMs": 375.0,
  "delayFeedback": 0.4,
  "delayDamping": 0.3,
  "delayWetLevel": 0.7,
  "mainVolume": 1.0,
  "pads": [
    {
      "index": 0,
      "name": "Kick",
      "midiNote": 36,
      "chokeGroup": 0,
      "volumeDB": 0,
      "volume": 1.0,
      "sampleFilename": "kick.wav",
      "eqLow": 2.0,
      "eqMid": 0,
      "eqHigh": 0,
      "eqLowFreq": 80,
      "eqMidFreq": 1000,
      "eqHighFreq": 5000,
      "pan": 0,
      "reverbSend": 0.1,
      "dryLevel": 1.0,
      "delaySend": 0,
      "playbackRate": 1.0,
      "outputBus": 1,
      "trimStart": null,
      "trimEnd": null,
      "fadeOut": 5.0,
      "startDelay": 0,
      "attackMs": 3.0,
      "gain": 2.0,
      "sampleMode": "single"
    },
    {
      "index": 1,
      "name": "Snare",
      "midiNote": 38,
      "chokeGroup": 0,
      "volume": 1.0,
      "sampleFilename": "snare_med.wav",
      "reverbSend": 0.3,
      "delaySend": 0.25,
      "outputBus": 2,
      "fadeOut": 10.0,
      "sampleMode": "velocityLayers",
      "layers": [
        { "sampleFilename": "snare_soft.wav", "velocityLow": 1, "velocityHigh": 42, "trimStart": null, "trimEnd": null },
        { "sampleFilename": "snare_med.wav", "velocityLow": 43, "velocityHigh": 84, "trimStart": 1024, "trimEnd": 22050 },
        { "sampleFilename": "snare_hard.wav", "velocityLow": 85, "velocityHigh": 127, "trimStart": null, "trimEnd": null }
      ]
    },
    {
      "index": 2,
      "name": "Closed HH",
      "midiNote": 42,
      "chokeGroup": 1,
      "volume": 1.0,
      "sampleFilename": "hihat_closed.wav",
      "sampleMode": "roundRobin",
      "roundRobinMode": "sequential",
      "roundRobinSamples": [
        { "filename": "hihat_closed_1.wav", "trimStart": null, "trimEnd": null },
        { "filename": "hihat_closed_2.wav", "trimStart": null, "trimEnd": null },
        { "filename": "hihat_closed_3.wav", "trimStart": 100, "trimEnd": 20000 }
      ]
    },
    {
      "index": 3,
      "name": "Open HH",
      "midiNote": 46,
      "chokeGroup": 1,
      "volume": 0.85,
      "sampleFilename": "hihat_open.wav",
      "reverbSend": 0.2,
      "playbackRate": 0.94,
      "allowOverlappingRetrigger": true,
      "fadeOut": 50.0
    }
  ]
}
```

*Note: The example above shows only 4 pads for brevity. When authoring new kits, include all 16 bank A pads (index 0–15) for clarity; add `bankPads` (indices 16–63) only when banks B–D hold sounds. Empty pads should have `"sampleFilename": null` (or `""`). On import, missing indices are filled with GM-mapped empty pads and any omitted field falls back to its default.*

### Minimal Empty Pad

Because every field defaults on import, the smallest valid pad object is simply `{}`:

```json
{}
```

A more explicit but still-minimal form:

```json
{
  "index": 4,
  "sampleFilename": null
}
```


## Trim Points

`trimStart` / `trimEnd` (on pads, single-sample versions, velocity layers and round-robin samples) are frame numbers **in the sample file's own sample rate**, counted from the start of the file in forward order — the same numbers the Sample Editor shows and writes. Tapko decodes every sample at the host's rate, and since 4.0 converts the stored trims to that rate when it loads the sample (`LoadedSample.kernelTrims`), so a trimmed pad plays the same region at 44.1, 48 or 96 kHz.

Before 4.0 the stored numbers were used as host-rate frames as they were, so on a file whose rate differed from the host's (a 44.1 kHz file in a 48 kHz host) the pad played a region about 8 % earlier and shorter than the Sample Editor showed. The format is unchanged; kits saved by any version are read the same way. Opened in 4.0, such a pad now plays the region the editor shows; where file and host rate match, nothing changes. An older Tapko keeps its old behaviour with the same kit.

## Audio File Requirements

### Supported Formats

| Extension | Format |
|-----------|--------|
| `.wav` | WAV (PCM recommended) |
| `.aif` / `.aiff` | AIFF |
| `.mp3` | MPEG Layer 3 |
| `.m4a` | AAC / Apple Lossless |
| `.caf` | Core Audio Format |
| `.flac` | Free Lossless Audio Codec |

### Recommendations

- **Preferred format:** 16-bit or 24-bit WAV at 44100 Hz
- **Sample rate:** Any sample rate is accepted; Tapko converts to the host's sample rate on load
- **Channels:** Mono or stereo. Mono files are played as dual-mono.
- **Duration:** Typical drum samples are under 2 seconds. Longer loops work on loop pads (`playMode` `"loop"`/`"loopHold"`, since 4.0); cut them to whole bars so tempo sync and Auto length work. Tapko loads at most **60 seconds** per sample — longer files are accepted, but only their first 60 seconds play.
- **File size:** Keep individual samples under 10 MB. Total kit archive should be under 50 MB for reasonable download times.
- **Performance:** Larger/more complex kits (many velocity layers, layered pads, long tails, heavy reverb/EQ/routing) use more CPU during playback.

### Filename Rules

- Filenames are case-sensitive
- Use only ASCII letters, digits, hyphens, underscores, and dots
- Avoid spaces (use underscores instead)
- Filenames in `kit.json` must exactly match filenames in the archive
- No path traversal (`../`) or absolute paths (`/`) allowed
- Every sample filename in `kit.json` (`sampleFilename`, `singleVersions`, `layers`, round-robin `filename`) must be a plain file name: one name, no folders, not hidden. Since 4.1 the importer keeps only the last part of a path (`"Samples/kick.wav"` → `"kick.wav"`, `"../../x.wav"` → `"x.wav"`), clears a name that can't be made plain (`".."`, `".hidden.wav"`; a round-robin sample with one is dropped), and Tapko never loads a sample through a name with a `/` in it

## ZIP Archive Requirements

### Compression Methods

| Method | Supported |
|--------|-----------|
| Store (method 0) | Yes — recommended for export |
| Deflate (method 8) | Yes — accepted on import |
| Other methods | Not supported — will fail with "Not a valid .tapkokit file" |

### Security Constraints

The importer enforces these safety checks:
- **Path traversal protection:** Filenames containing `../`, starting with `/`, or starting with `..` are rejected
- **Symlink resolution:** The resolved file path must stay within the extraction directory
- **Decompression size limit:** Individual files larger than 256 MB after decompression are rejected
- **Total size and entry limits (since 4.1):** an archive may list at most 20,000 entries and unpack to at most 1 GB in all (declared sizes, checked before anything is written). Backups (`.tapkobackup`) and media libraries (`.tapkomedia`) may hold up to 65,535 entries and 4 GB, the most a plain (non-ZIP64) ZIP holds
- **Exact sizes (since 4.1):** every file must unpack to exactly the size the archive declares (a stored file's two sizes must match); otherwise the import fails as damaged
- **Kit name:** the kit's folder is its name with only letters, digits, spaces, `-` and `_` kept. Since 4.1 a name with nothing left (only emoji or punctuation, like `"🥁🥁"`) gets `" Kit"` added (`"🥁🥁 Kit"`; a blank name becomes `"Untitled Kit"`), and an import whose folder another kit uses (`"Kit (2)"` and `"Kit 2"` share `Kit 2`) is treated as a name clash: Keep Both adds `" 2"`, `" 3"`, Overwrite replaces that kit
- **Overwrite is a swap (since 4.1):** the import is unpacked and checked once, off the main thread, then the new kit is built in a hidden folder next to the old one and swapped in; if that fails, the old kit is untouched
- **ZIP magic number:** The file must start with `PK\x03\x04` (standard ZIP local file header signature)

## Default MIDI Note Mapping

Tapko uses a General MIDI drum layout by default:

| Pad Index | MIDI Note | Default Name |
|-----------|-----------|-------------|
| 0 | 36 | Kick |
| 1 | 38 | Snare |
| 2 | 42 | Closed HH |
| 3 | 46 | Open HH |
| 4 | 41 | Low Floor Tom |
| 5 | 43 | Hi Floor Tom |
| 6 | 45 | Low Tom |
| 7 | 47 | Low-Mid Tom |
| 8 | 48 | Hi-Mid Tom |
| 9 | 50 | High Tom |
| 10 | 49 | Crash 1 |
| 11 | 51 | Ride 1 |
| 12 | 39 | Hand Clap |
| 13 | 54 | Tambourine |
| 14 | 56 | Cowbell |
| 15 | 37 | Side Stick |

Kit authors can override MIDI notes per pad. The mapping above is just the default used by `Default Kit`.

Pads in banks B–D (indices 16–63, under `bankPads`) default to note 60 + index − 16: bank B = 60–75, C = 76–91, D = 92–107, so every one of the 64 pads has its own note. When pads share a note (and channel), bank A pads and bank B–D pads whose settings were changed (for example a learned note) map in index order and the last one wins, as before banks; an untouched bank B–D pad only takes its default note when no other pad holds it, so it never steals a bank A pad's note.

## Server API Integration

If you're building a kit distribution server, the expected API contract is:

> The store fields added for the redesigned Kit Store (categories, featured kits, icons/banners, homepage links) are specified in `KIT_STORE_API.md` (kept with the server, not published here). They are additive; everything below still applies.

### List Kits

```
GET /api/kits
```

Response:
```json
{
  "kits": [
    {
      "id": "my_drum_kit",
      "name": "My Drum Kit",
      "description": "A punchy acoustic kit",
      "author": "Your Name",
      "sampleCount": 8,
      "fileSize": 2048000,
      "downloadURL": "/api/kits/my_drum_kit/download",
      "category": "Acoustic",
      "license": "CC BY 4.0",
      "licenseURL": "https://creativecommons.org/licenses/by/4.0/",
      "authorURL": "https://example.com/your-name",
      "sourceName": "Example Pack",
      "sourceURL": "https://example.com/packs/example-pack",
      "attribution": "Contains sounds by Example Author"
    }
  ]
}
```

| Field | Type | Description |
|-------|------|-------------|
| `id` | string | Unique identifier (URL-safe slug) |
| `name` | string | Display name |
| `description` | string | Short description |
| `author` | string | Kit author name |
| `sampleCount` | integer | Number of samples in the kit |
| `fileSize` | integer | Size of the .tapkokit file in bytes |
| `downloadURL` | string | Relative or absolute URL for downloading |
| `category` | string | Optional category/group label for browsing |
| `license` | string | Optional short license label (e.g. `CC BY 4.0`) |
| `licenseURL` | string | Optional URL to full license text |
| `authorURL` | string | Optional URL to author/profile page |
| `sourceName` | string | Optional source/site/pack label |
| `sourceURL` | string | Optional URL to original source page |
| `attribution` | string | Optional free-form attribution text |

**Required fields:** `id`, `name`, `description`, `author`, `downloadURL`  
**Optional fields:** all others.

**Backward compatibility / key aliases accepted by Tapko client:**  
The client accepts both camelCase and snake_case for several fields:
- `sampleCount` or `sample_count`
- `fileSize` or `file_size`
- `downloadURL`, `downloadUrl`, or `download_url`
- `authorURL`, `authorUrl`, or `author_url`
- `license` or `licence`
- `licenseURL`, `licenseUrl`, `license_url`, `licenceURL`, `licenceUrl`, or `licence_url`
- `sourceName` or `source_name`
- `sourceURL`, `sourceUrl`, or `source_url`
- `attribution`, `attributionText`, or `attribution_text`
- `category`, `kitCategory`, or `kit_category`

### Download Kit

```
GET /api/kits/{id}/download
```

Response: The raw `.tapkokit` file (ZIP binary data) with appropriate headers:

```
Content-Type: application/zip
Content-Disposition: attachment; filename="my_drum_kit.tapkokit"
```

**Important:** The response body must be a valid ZIP file. If the server returns HTML, JSON error pages, or other non-ZIP content, the client will report "Not a valid .tapkokit file".

## Backward Compatibility on Import

Tapko's `.tapkokit` importer is deliberately lenient so older, hand-authored, or third-party kits can load without editing. The guarantees are:

- **Any field may be omitted.** Every top-level and pad field has a documented default (see tables above). Missing fields never cause an import to fail.
- **Empty strings equal `null`.** Any `sampleFilename` (top-level pad, `singleVersions`, `layers`) or round-robin `filename` may be either `null` **or the empty string `""`** to mean "no sample". Empty-string entries are silently skipped during sample validation.
- **`version` is optional.** A missing `version` field is treated as `1`. Versions `1` and `2` both always import; only `version > 2` is rejected as unsupported.
- **`name` derives from the filename.** If `kit.json` has no `name` (or an empty one), the importer uses the `.tapkokit` filename (without extension) as the kit name.
- **Pads are normalized to 64 entries (four banks).** `pads` holds bank A and `bankPads` (optional, since 4.0) banks B–D. Missing indices are filled with empty pads (GM-mapped in bank A). The first pad seen at each index wins; a duplicate or out-of-range pad takes the first free slot (bank A first), and is dropped only when all 64 are taken.
- **Identity fields default.** `index` defaults to the pad's position in the array, `name` to `"Pad {n+1}"`, `midiNote` to the GM default for that index, `chokeGroup` to `0`, and `volume`/`volumeDB` to unity (`1.0` / `0 dB`).
- **Volume is expressed in dB (with linear fallback).** New kits write both `volumeDB` (dB, matches the on-pad reading and swipe range ±18 dB) and `volume` (legacy linear multiplier). Old kits that only carry `volume` are imported unchanged — the loader treats them as linear and the UI converts to dB for display via the cubic-aware formula `dB = 60 · log₁₀(volume)` (since the DSP kernel cubes the stored linear value). A legacy `"volume": 1.25` (previously shown as `125%`) therefore displays as approximately `+5.8 dB` on the pad after import — matching the actual audible gain — with no manual editing required.
- **Unknown values fall back (since 4.1).** An enum value this Tapko doesn't know (a newer Tapko's `sampleMode`, `roundRobinMode`, `playMode`, `loop.quantize`, `reverbType`, `delayCharacter`, `delaySyncDivision`, `velocityCurve`, `functionPadPlacement`, a function pad's `color`/`mode`/`actionType`, Sound FX `mode`s, an action's `bus`/`bankTarget`) decodes as that field's default (single, sequential, one shot, off, hall, clean, 1/8, linear, bottom, …) instead of failing the kit; an action with an unknown `kind` is skipped as before. Before 4.1 one unknown value made the whole kit fail to load.
- **Sample-file references must still resolve.** If a non-empty `sampleFilename` is present but the file is missing from the archive, the import fails with a "missing sample" error. This is intentional — silently dropping a referenced sample would produce a broken pad.

This means the *only* hard requirements for a successful import are: (1) a valid ZIP archive, (2) a `kit.json` file inside it, (3) all *non-empty* sample filenames referenced from `kit.json` must exist in the archive.

## Importing Koala Sampler Songs (since 4.0)

Kits → Import also accepts a Koala Sampler song (`.koala`, "Share Koala Song" in Koala). It isn't a `.tapkokit`: `KoalaKitImporter.swift` turns it into an ordinary Tapko kit, so nothing in this format changes. Older Tapko versions open the result with bank A only (see Pad Banks). Koala doesn't document the file; this describes files saved by Koala 2.0.x.

**What's inside a `.koala`:** a plain ZIP with

| Entry | Used for |
|---|---|
| `sampler/sampler.json` | `pads` (64 entries, banks A–D of 16; each placed by its string `pad` number, not by list order) and `samples` (id → metadata) |
| `sampler/<sampleId>.wav` | The pad sounds |
| `mixer.json` | `buses[bank]`: `name`, `volume` (dB, added to each pad's gain); the bus FX chains are not imported |
| `song.json` | `name` → the kit name (else the file name) |
| `sequence.json`, `fx.json`, `midiMapping.json` | Not imported |

**Kit:** the song becomes one kit named `<song>` (a name clashing with an existing kit, or using its folder, gets " 2", " 3"). Koala's banks map 1:1 onto Tapko's pad banks: Koala pad `pad` *n* (0–63) → Tapko pad index *n*, so A1…A16 land in `pads` and banks B–D in `bankPads`, each with Tapko's default MIDI note for that pad (bank A GM, B 60–75, C 76–91, D 92–107). Empty pads keep their default names; empty bank pads stay untouched (not written). A song using only bank A gives the same kit.json as before banks. All samples go into the kit's one `Samples/` folder (unique names; a sample used on several pads is copied once). The kit opens on the first bank with sounds.

**Sample pads** (`"type": "sample"`) → a single-sample pad playing a copy of the WAV:

| Koala | Tapko |
|---|---|
| `label` (audio extension removed) | `name` (empty → the pad's default name) |
| `vol` (linear) + bank bus volume | `gain` = 20·log₁₀(vol) + bus dB, clamped ±24; `volume` stays 1 |
| `pan` 0–1 (0.5 = centre) | `pan` −1…1 |
| `pitch` (semitones) | `playbackRate` = 2^(st/12), clamped 0.5–2 (±12 st) |
| `start` / `end` (frames) | `trimStart` / `trimEnd` (nil at the file's start/end) |
| `attack` / `release` (seconds) | `attackMs` 1–200 / `fadeOut` 1–2000 (0 keeps Tapko's default) |
| `chokeGroup` 1–8 | `chokeGroup` (others: not choked, reported) |
| `oneshot`, `looping` | `playMode`: One-Shot / Hold / Loop / Loop While Held |
| `hasLoopPoint` + `loopPoint` | `loop.startMs` (Loop Start) |
| `reverse`, `muted` | `reverse`, `muted` |
| `eq` (when `enabled`) lo/mid/hi `gain`, `freq` | `eqLow/Mid/High` (±12), `eqLowFreq/MidFreq/HighFreq` clamped to Tapko's ranges; Q ignored |

**Chopper pads** (`"type": "synth"`, `"synth": "CHOPPER"`): one file, `chops.slices[].start` slice points, settings in `synthParams.padParams` (as above). Each slice (to the next slice, the last to the file's end, within 60 s) is written as its own 32-bit float WAV at the file's rate (`LoopSlicer.writeSlice`), at most 5. `TRIGGER MODE` 1 → velocity layers (slice 1 softest, ranges split evenly), 2 → round robin random, 3 → round robin sequential, anything else → sequential and reported (the numbers were read from songs whose banks were named Velocity/Random/Next). `ONE SHOT` 0 → Hold; `MONO` 0 → Allow Overlapping Retrigger.

**Other pad types** with a sample play it as a plain sample (reported). Booleans may be JSON booleans or the strings `"true"`/`"false"`.

**Not carried over (listed in the import report where it matters):** Koala's FX buses and performance FX, sequences, Tone, time-stretch, ping-pong loops, colours, pitch beyond ±12 st, more than 5 slices, choke groups outside 1–8.

## Importing SFZ Instruments (since 4.0)

Kits → Import also accepts an [SFZ](https://sfzformat.com) instrument. `SFZKitImporter.swift` turns each `.sfz` into an ordinary Tapko kit, so nothing in this format changes and older Tapko versions open the result.

**What can be picked:** the folder holding the `.sfz` and its samples (the importer allows `.folder`), a `.zip` of it (a ZIP is treated as SFZ only when it holds an `.sfz` and no `kit.json`, read from its central directory), or a single `.sfz`. iOS only lets Tapko read the picked item, so a lone `.sfz` whose samples sit next to it usually reports them missing; the report says to pick the folder or a zip. Up to 8 `.sfz` files (4 folder levels deep, `__MACOSX` skipped) become one kit each, named after the file (" 2", " 3" on a clash, including a name that would use another kit's folder). Sample paths are resolved relative to the `.sfz` (plus `default_path`), `\` and `/` both work, matched case-insensitively; iCloud placeholders that aren't downloaded are reported.

**Parsing:** `<control>`, `<global>`, `<master>`, `<group>`, `<region>` with inheritance (a region takes its group's, master's and global's opcodes), `#define $NAME value`, `#include "file"` (inside the picked folder or zip; since 4.1 a file that includes itself, directly or through others, is skipped, and includes stop at 8 levels deep, 256 files or 16 MB of text, with a note in the report), `//` and `/* */` comments, sample names with spaces, note names (`c4` = 60, `c#4`/`db4` = 61), `note_offset`/`octave_offset`. `<curve>`, `<effect>` and `<midi>` are ignored (effects are reported).

**Placement:** regions are grouped by key (`key`, or `pitch_keycenter`/`lokey` for a range). A key that is a GM drum note of bank A (36 kick, 38 snare, 42/46 hats, …) goes to that pad; the other keys fill free pads in index order A1 → D16 and get the key as `midiNote`, so a MIDI controller still plays them on their SFZ key. More than 64 keys: the rest are left out and reported. The kit opens on the first bank with sounds.

**Per pad:**

| SFZ | Tapko |
|---|---|
| Different `lovel`/`hivel` ranges on one key | `sampleMode: "velocityLayers"`, ranges made contiguous over 1–127 (more than 5: five spread over the range are kept) |
| `seq_length`/`seq_position` | `roundRobin`, `sequential`, in `seq_position` order |
| `lorand`/`hirand` | `roundRobin`, `random` |
| Several regions on one key and range otherwise | `layered` (max 5) |
| `offset`, `end` | `trimStart`, `trimEnd` (= `end` + 1), file frames |
| `volume` (+ `global_`/`master_`/`group_volume`), `amplitude` | `gain` (dB, ±24) |
| `pan` (−100…100) | `pan` (−1…1) |
| `transpose`, `tune`, (`key` − `pitch_keycenter`) × `pitch_keytrack` | `playbackRate` (clamped ±12 st; `pitch_keycenter` defaults to 60 as in SFZ) |
| `ampeg_attack`, `ampeg_release`, `ampeg_delay` | `attackMs` (1–200), `fadeOut` (1–2000), `startDelay` (0–500) |
| `group` + `off_by` | One Tapko choke group (1–8) per set of SFZ groups linked by `off_by` |
| `loop_mode=loop_continuous` / `loop_sustain` | `playMode: "loop"` / `"loopHold"`; `loop_end` → `trimEnd`, `loop_start` → `loop.startMs` |
| `loop_mode=one_shot` / `no_loop` | `oneShot` (plays to the end) |
| `direction=reverse` | `reverse: true` |
| `region_label`, `group_label` | Pad name (else the sample file name) |

A layer's or round robin's own gain/pan/trims go on its `VelocityLayer`/`RoundRobinSample` when they differ from the pad's. Samples are copied into the kit's `Samples/` under unique names (extension kept).

**Not carried over** (the import report names each of these except filters, modulation and CC logic): release triggers (`trigger=release`), SFZ oscillators (`sample=*sine`…), effects, filters and LFOs/EGs other than the amp envelope, CC/keyswitch logic, more than one key per region (a melodic range plays at its root key only), pitch beyond ±12 st, more than 8 choke groups, unsupported audio (`.ogg`, `.wv`, …; Tapko reads WAV, AIFF, CAF, MP3, M4A, FLAC) and missing samples. A loop pad ends at `loop_end`, so a release tail after it isn't played.

## Format Changes by Version

Every change keeps `version` at `2` and is optional on import, so older kits load unchanged and older Tapko versions ignore keys they don't know (and drop them if they save the kit).

| Since | Keys / meaning | Older Tapko |
|-------|----------------|-------------|
| 2.7 | `version` `2`; `eqLowFreq`/`eqMidFreq`/`eqHighFreq`, `dryLevel`, `delaySend`, `playbackRate`, the delay settings, `reverbWetLevel` | Refuses `version` 2 if it predates 2.7 |
| 2.7.1 | `delaySyncEnabled`/`delaySyncDivision` | Delay runs free at `delayTimeMs` |
| 2.8.0 | Tapko Space reverb/delay fields and preset ids | Plays the original reverb/delay settings |
| 2.9.0 / 3.0 | Pad `soundFX`; kit `category`; function pad `mode` + `actions` (legacy `actionType`/`actionConfig` mirrored); `sequencer` action kind | Plays without effects; skips unknown actions |
| 4.0 | Pad `reverse`, `playMode`, `loop` (`crossfadeMs`, `quantize`, `syncEnabled`, `beats`, `keepPitch`, `startMs`; `quantize` `"loopEnd"` = End of Loop) | Plays the pad forwards, one-shot |
| 4.0 | Kit `velocityCurve` | Linear velocity |
| 4.0 | Kit `bankPads` (pads 16–63, banks B–D) | Opens bank A only |
| 4.0 | Function pad `midiNote`/`midiChannel`; action kinds `stopLoops` and `bank` (`bankTarget`) | Ignores the note; skips the actions |
| 4.0 | A silent pad (volume Off) writes `volume: 0` and no `volumeDB` | Reads `volume` 0 (silent) |
| 4.0 | Trims are read as **file** frames at any host rate (no key change; see Trim Points) | Uses them as host-rate frames |
| 4.1 | Pad `soundFX.bass` (bass shaper); `"bass"` in a `soundFX` function pad action's `effects` | Plays the pad without the bass shaper; the action leaves it out |
| 4.1 | Kit `outputFX`; action kinds `outputFX` (`outputSections`) and `glitch` (`glitchMode`, `glitchBeats`) | Plays without Output FX; skips the actions |

**4.0 features that don't change the format:** drag to reorder pads (writes ordinary pad objects at their new indices), Slice Across Pads (one WAV per slice in `Samples/`, ordinary single-sample pads), Render Pad, Koala and SFZ import (ordinary kits, see above), live loop edits and Stop All Loops (beyond its action kind). E-Drums mode and the other device settings under Global (Non-kit) Settings are never stored in kits.

**More 4.0 features that don't change the format:** the pad screen transport (Play/Stop and BPM), Keep Pitch renders with Signalsmith Stretch (`keepPitch` as before), the Program Change Switches Kits device setting, the pad editor's One Shot / Loop split (still `playMode` `oneShot`/`hold`/`loop`/`loopHold`; a loop pad with velocity layers, round robin or layered samples from an older kit keeps playing them), Choke Group shown as Play Group on Loop pads (`chokeGroup` unchanged), Velocity Splits (moved splits are the layers' own `velocityLow`/`velocityHigh`), the Sample Editor's kernel playhead and Snap to Hits.

## Validation Checklist

When creating `.tapkokit` files for distribution:

- [ ] File is a valid ZIP archive (starts with `PK\x03\x04`)
- [ ] Contains `kit.json` at the root (or one level deep)
- [ ] `kit.json` has `"version": 1` or `"version": 2` (or omit — defaults to `1`)
- [ ] `kit.json` includes up to 16 pad entries under `pads` (indices 0–15) and, for banks B–D, up to 48 under `bankPads` (indices 16–63); missing indices are filled with defaults on import
- [ ] All non-empty `sampleFilename` values reference files that exist in the archive
- [ ] All non-empty velocity layer `sampleFilename` values reference files that exist in the archive
- [ ] All non-empty round robin `filename` values reference files that exist in the archive
- [ ] Velocity ranges are contiguous (1–127, no gaps) when layers are present
- [ ] `sampleMode` is one of `"single"`, `"velocityLayers"`, `"roundRobin"`, or `"layered"` (if present)
- [ ] `outputBus` is 0–8 (if present)
- [ ] `playMode` is one of `"oneShot"`, `"hold"`, `"loop"`, `"loopHold"` and `loop.quantize` one of `"off"`, `"beat"`, `"bar"`, `"loopEnd"` (if present; unknown values fall back to the defaults)
- [ ] `velocityCurve` is one of `"linear"`, `"soft"`, `"hard"`, `"fixed"` (if present)
- [ ] Function pad `midiNote` is 0–127 and `midiChannel` 0–16 (if present); an action's `pads` are indices 0–15
- [ ] `functionPadPlacement` is one of `"top"`, `"bottom"`, `"left"`, `"right"` (if present)
- [ ] `functionPads` contains at most 4 entries (Tapko normalizes to exactly 4), each with at most 8 `actions`
- [ ] `actionType` (if present) is one of `"none"`, `"loadKit"`, `"sendCC"`
- [ ] Audio files are in a supported format (wav, aif, aiff, mp3, m4a, caf, flac)
- [ ] No path traversal in filenames (no `../` or leading `/`); sample filenames in `kit.json` are plain file names
- [ ] At most 20,000 entries and 1 GB unpacked; declared sizes match the data
- [ ] `createdAt` is a valid ISO 8601 date string (or omit — defaults to the import time)
