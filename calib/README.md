# Reflow model calibration (FAU FAPS data)

Fits the lumped board model used by the thermal tasks to measured reflow profiles from
S. Meier, A. Gökçen, J. Franke, M. Ockel, *Reflow soldering data: low-melting-point and recycled solder
pastes in SMT*, FAU FAPS, Zenodo record 24473325 (CC BY 4.0). The data is not redistributed here;
download archives 01 and 02, unzip them into one folder and point `FAPS_DATA` at it.

Oven: Rehm VXP+ Nitro 4200/834 VAC, 11 heated zones (8 preheat, 2 peak, vacuum) over 4550 mm, 4 cooling
zones. Zone lengths are not documented and are assumed equal (413.6 mm).

Model: `dT/dt = (T_air(x) - T) / tau`, air temperature = zone set-points (scaled by an air factor) blended
across zone boundaries; separate time constant in the cooling section. One global parameter set for all
11 Study 1 runs (two pastes, 3 to 4 profiles, 3 speeds), per-run entry time fitted.

Result (`python3 fit.py`, see `fit_faps_study1.png`):

| | value |
| --- | --- |
| Board time constant | 23 s |
| Air factor | 1.01 |
| Zone blend width | 716 mm |
| Mean RMSE over the whole profile | 10.2 °C |
| Mean absolute peak error | 10 to 11 °C (max 25 °C) |
| Held-out paste (fit on one paste, test on the other) | 10.8 to 12.3 °C RMSE |

Known gap: OM-565 HRL3 peaks are under-predicted by 13 to 26 °C. Those profiles run the vacuum zone
60 °C above the previous zone; a vacuum dwell did not explain it. Unequal zone lengths or a stronger
heat transfer in the vacuum/peak zones are the likely causes; the data does not document either.
