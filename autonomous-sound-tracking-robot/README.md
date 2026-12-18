# Autonomous Sound-Tracking Robot

**Austin Phuong & Jaysen Lin · UC Davis · EEC 10 final project**

We built a two-wheel robot that steers toward a speaker playing music. Two microphones give the robot a simple steering cue. When one side hears a stronger signal, the robot turns toward it. Once the levels match closely, it drives forward.

<img src="images/robot.jpg" alt="Two-wheel robot with a red MSP432 LaunchPad wired to a green stereo microphone board" width="440">

*Our assembled robot with the stereo microphone board mounted across the front of the chassis.*

## Objective and outcome

The goal was to follow a moving sound source while staying parked in background noise. Our team observed the robot tracking the speaker and adjusting its heading in real time. We did not record tracking accuracy, range or response latency.

## How the robot chooses a direction

```mermaid
flowchart TD
    L[Left microphone and amplifier] --> A[MSP432 dual ADC inputs]
    R[Right microphone and amplifier] --> A
    A --> F[High-pass then low-pass filtering per channel]
    F --> P[Average ten peaks per channel]
    P --> D[Compare levels and recent history]
    D --> M[GPIO direction and PWM motor control]
    M --> W[Left and right wheels]
```

The high-pass stage reduces offset and slow drift. The low-pass stage suppresses high-frequency noise. For each microphone, we split 1,000 filtered samples into ten blocks of 100, found the maximum in each block and averaged those ten values. A single loud transient then affects only one term in the average.

| Sound cue | Motor command |
|---|---|
| Neither channel clears the noise threshold | Stop |
| Left channel clearly stronger | Turn left |
| Right channel clearly stronger | Turn right |
| Audible signal with nearly equal levels | Drive forward |
| Sudden level drop while driving forward | Attempt a timed 180° pivot |

**The hardest case was a speaker behind the robot.** A centered source can produce similar levels in front and behind. We used a sharp decrease during forward travel as a cue to turn around. A quieter passage in the music can cause the same decrease. A useful follow-up would be to compare the level before and after a short exploratory turn.

## Bench measurements

We checked solder joints with a multimeter, examined the stereo circuits in Scopy and programmed the TI MSP432 LaunchPad in Code Composer Studio. Selected measurements from the Lab 5 analog front-end sweep show how closely the channels tracked each other.

| Input | Left J2 (Vpp) | Right J4 (Vpp) | Absolute difference (V) |
|---|---:|---:|---:|
| 2 kHz | 1.890 | 1.870 | 0.020 |
| 8 kHz | 1.570 | 1.610 | 0.040 |
| 16 kHz | 1.010 | 0.910 | 0.100 |
| 20 kHz | 0.543 | 0.623 | 0.080 |
| 30 kHz | 0.143 | 0.143 | 0.000 |

At 2 kHz the channels differed by 20 mV peak-to-peak, about 1.1% of their mean. Channel imbalance matters because it can bias the robot toward one side even with a centered speaker. These measurements describe the analog circuit before digital processing.

## Try the steering logic

From this directory, run [steering_model.py](steering_model.py) with Python 3. On Windows use `py steering_model.py`. On macOS or Linux use `python3 steering_model.py`. No additional packages are required.

The desktop model was added for this portfolio. It starts with filtered samples and tests the peak calculation, input length and six steering scenarios. Its thresholds and decision priority are illustrative. It does not operate the motors or simulate the acoustic environment.

## Hardware verification plan

1. Play a steady tone from the center and compare both amplifier outputs. Repeat with the motors running to check for interference.
2. Record both filtered levels in quiet conditions, then with a centered speaker. Set the detection threshold and steering tolerance from those measurements.
3. Move the speaker left and right at a fixed distance. Record the first steering command and time to realign.
4. Compare rear-source trials against front-source volume drops. Count successful pivots and false turns separately.

## Project files and attribution

The hardware and navigation description comes from our EEC 10 report, pages 69–74. The voltage data comes from page 45, Table 2. The course archive contains starter firmware with incomplete motor functions. The team's final CCS firmware and calibrated settings are unavailable here.

[Back to engineering portfolio](../README.md)
