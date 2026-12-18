# From logic gates to a playable game

[Final game](README.md) · [Verification guide](verification.md)

The four lab reports below show how display logic, arithmetic, storage and sequencing fit together. In Lab 6 the supplied shell handled these supporting functions while the team built the controller. Select any schematic to inspect the original image.

## Lab 2 · Driving a seven-segment display

Three switches selected one of eight input patterns. The design translated the truth table into sum-of-products and product-of-sums circuits. The display was active-low, so a zero lit a segment. With all switches low the expected digit was 9.

![Gate networks for the first two HEX0 segments](images/decoder.png)

**Connection to the game.** Reading a segment waveform required separating the logical digit from the polarity of each physical LED.

## Lab 3 · Choosing digits and adding values

A comparator detected values above 9. Multiplexers selected the ones digit and the tens display showed 1 for values 10–15. The same range includes the game's winning score.

![Comparator and multiplexers driving the displays](images/mux.png)

Three full adders formed a ripple-carry adder. Each stage passed its carry to the next. The inputs came from two groups of three switches and a separate carry-in.

![Three cascaded full adders](images/adder.png)

**Connection to the game.** The score datapath needs arithmetic to form a new total and selection logic to display it. The controller decides when that total becomes the stored score.

## Lab 4 · Holding state between clock edges

Gated latches illustrated when an input can pass through to an output. Edge-triggered flip-flops then provided a way to store a value across cycles.

![Gated latch schematic](images/latch.png)

![Four-bit register built from parallel storage elements](images/register.png)

**Connection to the game.** A register captures its next value on a clock edge. This explains why the controller must allow LOAD to update the score before it evaluates the comparison flags.

## Lab 5 · Building a die roller

A counter stepped through an assigned repeating sequence, stopped on command and returned to zero on reset. State tables and Karnaugh maps led to two implementations. The report counted 10 gates for the Moore design and 4 for the Mealy design for this particular sequence.

![Moore counter and display logic](images/counter.png)

![Lab 5 simulation showing counter transitions](images/waveform.png)

**Connection to the game.** The sequence is deterministic. The player's release timing determines which value is held. In the final design the controller commands the shell to start and stop rolling.

*Source figures from the preparatory report, pages 3, 8–9, 13, 15 and 19. The waveform belongs to Lab 5.*

[Continue to the final game](README.md)
