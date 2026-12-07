<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This design is a monophonic square-wave music player. A small on-chip ROM stores the
opening phrase of the Honkai: Star Rail main theme as a sequence of *pitch* and
*duration* pairs (durations in eighth notes). A sequencer walks the ROM, and for each
step a down-counter divides the input clock by half the note's period, toggling the
audio pin — that square wave is the tone you hear.

- One eighth note lasts `F_CLK / 4` cycles (120 BPM quarter notes when `F_CLK` matches the demo clock).
- The melody is 24 steps / 31 eighth notes and loops forever.
- `F_CLK` (in `src/project.v`) must match the clock set in the Tiny Tapeout Commander; it defaults to 50 MHz.

The melody is transposed down two octaves (A3–G4, 220–392 Hz) so it sounds pleasant on
a piezo buzzer rather than shrill.

## How to test

1. Set the demo board clock to 50 MHz (or change `F_CLK` in `src/project.v` to match your clock).
2. Hold `rst_n` low, then release it — the tune starts from the first note.
3. Connect a piezo buzzer (or the TT Audio Pmod) to `uio[7]`. The same signal is also on `uo[7]`.
4. `ui[7]` mutes the output (high = silent).
5. `ui[1:0]` shift the octave: `00` normal, `01` up one, `10` down one, `11` down two.
6. `uo[4:0]` shows the current step index, handy for debugging on the 7-segment display.

## External hardware

- Piezo buzzer, or the Tiny Tapeout Audio Pmod, on `uio[7]` / `uo[7]`.
