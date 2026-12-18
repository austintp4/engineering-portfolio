# FPGA Dice Game | Race to 15

**UC Davis · EEC 18 · Lab 6**  
Team · Austin Phuong, Cody Dowdell and Lance Valentine

The goal is to reach exactly **15** without going over. Hold the roll button to cycle the die and release it to finish a turn. A six goes straight into the score. For any other value, choose **Add** to take the points or **Pass** to keep the current score.

![Quartus top-level schematic showing the game shell and controller](images/top-level.png)

[Open full-size integration schematic](images/top-level.png) · [Explore the four preparatory labs](labs.md) · [Review test cases](verification.md)

## What we built

We designed a one-hot finite state machine in Quartus and connected it to the course-provided game shell. The shell conditions the buttons and switches, rolls the die, stores the score and drives the displays. Our controller tells it when to roll, increment the turn counter and load the score. It also holds the win or loss indication until reset.

## A turn, clock by clock

![Original state transition diagram with input conditions and outputs](images/states.png)

| Phase | Decision |
|---|---|
| Idle and roll | Start on a button press. Stay in roll until release. |
| Turn | Increment the turn count once. A six bypasses the choice state. |
| Player choice | Wait for Add or Pass. Pass takes priority because the load path requires `ADD AND NOT PASS`. |
| Load and evaluate | Pulse LOAD once. Allow the score register to update before reading EQ15 and GT15. |
| Result | Return to idle below 15, hold WIN at 15 or hold LOSE above 15. |

For example, with a score of 11 and a roll of 4, Add requests a load. During that cycle the comparator can still see 11. Evaluating on the following cycle lets the controller see 15 and assert WIN.

## Gate-level implementation

![Quartus controller with logic gates and one-hot state storage](images/controller.png)

[Inspect the controller at full resolution](images/controller.png)

One-hot encoding gave each state a separate signal to inspect in ModelSim. This made it easier to trace which transition fired. The trade-off was more state flip-flops than a compact binary encoding.

## Debugging and verification

Our first reset circuit only let the game restart from WIN or LOSE. That also kept the board from starting reliably. We removed the terminal-state condition so RESET could return the controller to its starting state from anywhere.

We checked waveforms with the supplied ModelSim testbench, revised the logic and exercised the physical controls on the FPGA board. The [verification guide](verification.md) lists expected behavior for repeating those checks.

## Project materials

These figures come from the EEC 18 lab reports. The final report contains the state diagram on page 3, the controller on page 4 and the top-level design on page 5. The editable Quartus project, shell and testbench were absent from the supplied files, so this is a design record. The schematic images cannot be compiled directly.

[Back to engineering portfolio](../README.md)
