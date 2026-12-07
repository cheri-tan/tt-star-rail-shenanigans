![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# HSR Song Player

A Tiny Tapeout design that plays the opening phrase of the Honkai: Star Rail main
theme on a piezo buzzer (or the TT Audio Pmod).

- [Read the documentation for project](docs/info.md)

## How it works

A 24-step ROM holds the melody as *pitch* + *duration* pairs. A sequencer walks the
ROM and a down-counter divides the clock by half the note's period, toggling
`uio_out[7]` / `uo_out[7]` to produce a square wave. The tune loops forever.

- Controls: `ui[1:0]` octave shift, `ui[7]` mute.
- Debug: `uo[4:0]` shows the current step index.
- `F_CLK` in [src/project.v](src/project.v) must match the clock set in the Tiny Tapeout
  Commander (defaults to 50 MHz).

## What is Tiny Tapeout?

Tiny Tapeout is an educational project that aims to make it easier and cheaper than ever to get your digital and analog designs manufactured on a real chip.

To learn more and get started, visit https://tinytapeout.com.

## Resources

- [FAQ](https://tinytapeout.com/faq/)
- [Digital design lessons](https://tinytapeout.com/digital_design/)
- [Learn how semiconductors work](https://tinytapeout.com/siliwiz/)
- [Join the community](https://tinytapeout.com/discord)
- [Build your design locally](https://www.tinytapeout.com/guides/local-hardening/)

## What next?

- [Submit your design to the next shuttle](https://app.tinytapeout.com/).
- Share your project on your social network of choice:
  - LinkedIn [#tinytapeout](https://www.linkedin.com/search/results/content/?keywords=%23tinytapeout) [@TinyTapeout](https://www.linkedin.com/company/100708654/)
  - Mastodon [#tinytapeout](https://chaos.social/tags/tinytapeout) [@matthewvenn](https://chaos.social/@matthewvenn)
  - X (formerly Twitter) [#tinytapeout](https://twitter.com/hashtag/tinytapeout) [@tinytapeout](https://twitter.com/tinytapeout)
  - Bluesky [@tinytapeout.com](https://bsky.app/profile/tinytapeout.com)
