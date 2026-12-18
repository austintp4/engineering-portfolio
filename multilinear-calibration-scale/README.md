# Multilinear Calibration Scale

**Group 24 · Austin Phuong, Nathaniel Garay, Landen Fernando and Ihamyr Garcia**

Our scale correctly counted **55 jelly beans** in the box and detected **7 removed**. Both estimates were exact, earning **100% on the jelly-bean challenge**.

| Group 24 demonstration | Actual | Scale estimate | Error |
|---|---:|---:|---:|
| Starting count | 55 | 55 | 0 |
| Beans removed | 7 | 7 | 0 |

These results cover the two counts shown above. In separate weight checks, the team reported differences of 1–2 g relative to the reference scale.

## My contribution

I designed the scale circuit, built the prototype on a breadboard and used a multimeter to verify continuity and voltage levels. Once the circuit worked as expected, I soldered the components onto the PCB with Ihamyr’s help. I calibrated the INA125 and summing amplifier gains and debugged the system from the power rails through the MATLAB display. Nathaniel wrote the original app. I helped fix the acquisition and conversion issues so we could use live measurements during the demonstration.

## 1 · Build and test the analog front end

| First breadboard prototype | Connected load cell |
|---|---|
| ![Initial amplifier wiring and trim potentiometer](images/breadboard.jpeg) | ![Breadboard wired to the load cell and scale platform](images/load-cell.png) |

The load cell produces a small differential voltage. The INA125 amplifies it, an inverting summing amplifier shifts the baseline, and an RC filter reduces fluctuations before the ADALM2000 digitizes the signal. The inversion explains why adding mass lowers the measured voltage.

**Debugging a flat output.** After a rebuild, both amplifier outputs stayed near zero. Pressing the load cell failed to change even the first stage, so I traced the fault upstream with a multimeter. A short between the supply and ground had pulled the rails down to about ±1 V. Correcting the wiring restored the unloaded INA output to near 0 V and the summing stage to 2.4–2.5 V.

| Bench check | Recorded result | What it verified |
|---|---|---|
| Test bridge | −16 mV versus −16.5 mV expected | Differential input before amplification |
| Summing stage, input grounded | 2.472 V | Within 1.12% of the 2.500 V target |
| Load cell, 0 to 63 g | INA output rose from −2 to +22 mV | 24 mV / 63 g ≈ 0.381 mV/g at this stage |
| RC filter at 4.78 Hz | 1.987 Vpp in, 1.377 Vpp out | About −3.2 dB, near the cutoff |

## 2 · Transfer the circuit to the board

| Component side | Solder side |
|---|---|
| ![Soldered scale prototype connected to the load cell](images/front.jpeg) | ![Underside of the board showing solder joints and jumper wires](images/back.jpeg) |

The final board used 100 Ω and 50 kΩ trim potentiometers. The 50 kΩ adjustment let us set the unloaded baseline close to 2.5 V. I checked continuity and measured individual nodes to distinguish a wiring fault from a gain or offset error.

## 3 · Fit voltage to mass

![MATLAB calibration graph and five measured points](images/fit.png)

| Mass (g) | Mean voltage (V) |
|---:|---:|
| 60 | 1.8482 |
| 170 | 0.8753 |
| 219 | 0.4817 |
| 302 | −0.2646 |
| 473 | −1.7522 |

We recorded the mean voltage at each known mass and fitted a straight line to the [five measurements](calibration.csv). The fitted voltage fell by **8.714 mV per gram**. The intercept was **2.3708 V** and **R² was 0.9999**.

To convert voltage back to mass, the app subtracts the intercept from the measured voltage and divides by the slope. It then subtracts the tare and rounds the net mass divided by 1.10 g per bean.

## 4 · Debug the MATLAB app and verify the reading

A failed acquisition could look like a steady 2.5 V measurement. I helped Nathaniel fix the readout so the app checks the M2K connection before sampling and displays the actual error. We also guarded the conversion against division by zero.

The app samples channel 1 at 10 kHz, averages 5,000 samples per half-second window and refreshes every 0.6 seconds.

![MATLAB live display showing 498.04 grams](images/live.png)

The app read **498.04 g** for a reference load of about **499 g**.

### MATLAB files

- [App Designer project](matlab/guicheckoffupdate.mlapp)
- [M2K hardware interface](matlab/M2K.m)

We used the Analog Devices libm2k MATLAB bindings with both files in the same folder. The app enables the M2K power outputs at ±5 V during startup. We verified the wiring before launching it, collected five calibration points, ran the fit and tared the container. The app starts with a default slope of −1, so only use readings after the calibrated indicator appears.

## Team contributions

- **Austin Phuong** — Designed the scale circuit, built and verified the breadboard prototype, soldered the PCB with Ihamyr, calibrated the amplifiers and helped debug the MATLAB app.
- **Nathaniel Garay** — Original MATLAB App Designer code.
- **Landen Fernando** — Led technical documentation and assisted with component selection.
- **Ihamyr Garcia** — Helped Austin solder the PCB, mapped the circuit, helped troubleshoot the GUI and prepared the schematic.

[Back to portfolio](../README.md)
