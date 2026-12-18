# Controller verification guide

[Game design](README.md) · [Preparatory labs](labs.md)

The team used the supplied ModelSim testbench and physical board controls. These are repeatable checks derived from the design, with expected outcomes. The reports do not provide individual pass counts.

| Starting point | Stimulus | Expected observation |
|---|---|---|
| Idle | Hold Roll for several clocks, then release | Roll stays active while held. Turn increments once on completion. |
| Score 7 | Roll 3, then Pass | Score stays 7. LOAD remains low. |
| Score 7 | Roll 3, then Add | One LOAD pulse. Score becomes 10. |
| Score 7 | Roll 3, then assert Add and Pass together | Pass wins. Score stays 7. |
| Score 9 | Roll 6 | Automatic load, then WIN at 15. |
| Score 11 | Roll 4, then Add | WIN follows the updated score comparison. |
| Score 13 | Roll 4, then Add | LOSE follows the update to 17. |
| Waiting for a decision | Assert reset | Return to the initial state without first finishing the game. |
| WIN or LOSE | Press Roll, then reset | Result holds until reset. |

## Waveform inspection

Group the conditioned inputs, one-hot state bits, TURN_INC, LOAD, EQ15, GT15, WIN and LOSE. Trigger on LOAD and compare the clock before and after the score update. Verify that only one state bit is asserted after each settled clock edge.

The shell conditions mechanical switches. To isolate a duplicate-add problem, compare the number of conditioned Add events against the number of LOAD pulses before inspecting the score register.
