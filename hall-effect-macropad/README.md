# Hall effect arrow keys

Planned build · RP2040 · Analog sensing

Build four magnetic keys that send USB arrow-key events. Measure each sensor independently to account for offsets.

## First bench test

Log readings at rest and full travel. Set separate press and release thresholds, then check that holding two keys produces both events without chatter.

## Suggested file layout

- `hardware/`
- `firmware/`
- `calibration/`

[Back to portfolio](../README.md)
