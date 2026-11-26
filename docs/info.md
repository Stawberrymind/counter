<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

The design is a decimal counter that shows 0 to 9 on a 7-segment display, then wraps back to 0. It has three parts:

- **Clock divider.** A 24-bit counter counts clock cycles. When it reaches `{ui_in, 16'h0000}`, it emits a one-cycle tick and starts again from 0. So the digit advances every `ui_in × 65536 + 1` clocks. With `ui_in = 0` it advances every clock, which is useful in simulation.
- **0–9 counter.** A 4-bit register adds 1 on each tick and goes from 9 back to 0.
- **Segment decoder.** A lookup table turns the digit into the seven segment signals (`uo[0]` = a … `uo[6]` = g, active-high). The segment outputs are registered, so they change cleanly on the clock edge without glitches. The decimal point (`uo[7]`) is always off.

Reset is synchronous: while `rst_n` is low, the divider and counter clear and the display shows "0".

| `ui_in` | Clocks per step | Step time at 50 MHz |
|---|---|---|
| 0 | 1 | 20 ns |
| 1 | 65,537 | 1.3 ms |
| 48 (0x30) | 3,145,729 | 63 ms |
| 255 (0xFF) | 16,711,681 | 0.33 s |

## How to test

1. Connect a common-cathode 7-segment display (or the demo board's on-board display) to `uo[0]`–`uo[6]`.
2. Set the `ui` switches to a large value, such as all on (255), so each count is easy to see.
3. Pulse reset. The display shows **0**.
4. Release reset. The display counts 0, 1, 2 … 9 and then wraps to 0, about three times a second at 50 MHz.
5. Lower the `ui` value to count faster. At 0 the display changes every clock and looks like an "8".

## External hardware

A 7-segment display, either common-cathode or the one on the Tiny Tapeout demo board.
