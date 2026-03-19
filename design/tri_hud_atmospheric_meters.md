# Tri-HUD Atmospheric Meters

Environmental Monitoring System

This document explains the **Atmospheric Monitoring Panel** used in the
Tri‑HUD suite. The panel presents real environmental chemistry data
using the OpenWeather Air Pollution API.

All pollutant concentrations are expressed in:

µg/m³ (micrograms per cubic meter)

Data originates from the JSON structure:

list\[0\].components

------------------------------------------------------------------------

# Panel Layout

The Atmos panel consists of three functional sections.

AEROSOL PM2 \| O3

OXIDANTS PM1 \| NO2

GAS ARRAY O3 NO SO CO NH3

AQI STATUS GOOD / FAIR / MODERATE / POOR / VERY POOR

Two paired meters display **primary environmental indicators**.\
The **Gas Array** provides a broader atmospheric chemistry fingerprint.

------------------------------------------------------------------------

# AEROSOL Meter

PM2 \| O3

## PM2 (PM2.5)

Fine particulate matter smaller than **2.5 micrometers**.

Sources include:

-   wildfire smoke
-   vehicle exhaust
-   combustion processes
-   atmospheric chemistry reactions

### Meter Scale

0 -- 200 µg/m³

### Green Zone

0 -- 12 µg/m³

### Typical Conditions

Clean air: 1--5\
Normal suburban air: 5--12\
Moderate pollution: 12--35\
Wildfire smoke: 50--200

------------------------------------------------------------------------

## O3 (Ozone)

Ground‑level ozone created by **photochemical reactions between sunlight
and NOx gases**.

Sources:

-   vehicle emissions reacting with sunlight
-   urban photochemical smog

### Meter Scale

0 -- 300 µg/m³

### Green Zone

0 -- 120 µg/m³

### Typical Conditions

Night / low sunlight: 10--40\
Typical daytime: 40--90\
High summer ozone: 90--140\
Severe smog: 140+

------------------------------------------------------------------------

# OXIDANTS Meter

PM1 \| NO2

This meter highlights **coarse particles and nitrogen oxides**.

## PM1 (PM10)

Represents particulate matter smaller than **10 micrometers**.

Typical sources:

-   dust
-   pollen
-   construction
-   soil disturbance

### Meter Scale

0 -- 300 µg/m³

### Green Zone

0 -- 50 µg/m³

Typical values:

Clean air: 5--20\
Dust or pollen: 20--50\
Heavy dust: 50--150

------------------------------------------------------------------------

## NO2 (Nitrogen Dioxide)

A combustion byproduct from engines and industrial burners.

Sources:

-   vehicle exhaust
-   diesel engines
-   power plants
-   industrial combustion

### Meter Scale

0 -- 200 µg/m³

### Green Zone

0 -- 40 µg/m³

Typical values:

Rural: 1--10\
Urban daytime: 10--40\
Heavy traffic: 40--80\
Pollution event: 80+

------------------------------------------------------------------------

# GAS ARRAY

O3 NO SO CO NH3

The Gas Array displays **five atmospheric gases simultaneously**.

Unlike the paired meters, the array shows **arrows only, without numeric
values**. The purpose is to reveal the **chemical signature of the air
mass** at a glance.

## O3

Ground‑level ozone. Indicates photochemical smog intensity.

## NO

Represents the **NOx family** (NO + NO₂).\
Indicator of traffic and combustion emissions.

## SO

Represents sulfur dioxide (SO₂).\
Associated with coal burning, shipping fuel, and heavy industry.

## CO

Carbon monoxide from incomplete combustion.

Typical range: 0 -- 5000 µg/m³

Urban levels often range: 100 -- 600 µg/m³

## NH3

Ammonia from agriculture and fertilizers.\
Usually extremely low in urban areas.

------------------------------------------------------------------------

# Example Atmospheric Conditions

## Clean Air

PM2 low\
O3 moderate\
PM1 low\
NO2 minimal

Gas Array pattern:

O3 moderate\
NO low\
SO near zero\
CO low\
NH3 near zero

Interpretation: normal atmospheric background.

------------------------------------------------------------------------

## Urban Traffic

PM2 moderate\
PM1 moderate\
NO2 high

Gas Array pattern:

O3 moderate\
NO high\
CO moderate

Interpretation: combustion‑driven pollution signature.

------------------------------------------------------------------------

## Wildfire Smoke

PM2 very high\
PM1 high

Gas Array pattern:

CO high\
O3 elevated

Interpretation: biomass combustion plume.

------------------------------------------------------------------------

## Industrial Pollution

SO elevated\
NO elevated

Interpretation: possible refinery or power plant emissions.

------------------------------------------------------------------------

# AQI Status Indicator

The panel also displays the **OpenWeather AQI index**.

Scale:

1 GOOD\
2 FAIR\
3 MODERATE\
4 POOR\
5 VERY POOR

Note: This is **not the U.S. EPA 0--500 AQI scale**, but a simplified
classification.

------------------------------------------------------------------------

# Meter Scaling and Arrow Behavior

The atmospheric meters use **linear vertical scales** to convert
pollutant concentration into arrow position.

General formula:

arrow_position = value / full_scale

This normalized value is mapped to the pixel height of the meter column.

Example:

PM2.5 value = 10 µg/m³\
Scale max = 200 µg/m³

Position ratio:

10 / 200 = 0.05

Arrow height therefore sits at roughly **5% of the meter height**.

------------------------------------------------------------------------

# Green Zone Logic

Each pollutant has a defined **green threshold** representing normal air
conditions.

If value ≤ green_limit:

Arrow remains inside the green zone.

If value \> green_limit:

Arrow rises above the green zone indicating degraded air quality.

Example thresholds:

PM2.5 green ≤ 12\
PM10 green ≤ 50\
O3 green ≤ 120\
NO2 green ≤ 40\
SO2 green ≤ 10\
CO green ≤ 1000\
NH3 green ≤ 10

------------------------------------------------------------------------

# Tick Gradient Behavior

The vertical tick column transitions from:

gray → maroon

The transition occurs around **70--95% of full scale**.

Purpose:

Provide a universal warning when pollutant levels approach extreme
ranges regardless of gas type.

------------------------------------------------------------------------

# Design Philosophy

The panel is designed around the principles of **instrument displays
used in aviation and spacecraft systems**:

-   emphasize pattern recognition
-   minimize text
-   enable rapid situational awareness
-   display chemical relationships visually

The **Gas Array acts like an atmospheric spectrometer**, showing the
chemical fingerprint of the surrounding air mass.

------------------------------------------------------------------------

# Data Source

OpenWeather Air Pollution API

https://api.openweathermap.org/data/2.5/air_pollution

Fields used:

pm2_5\
pm10\
o3\
no2\
so2\
co\
nh3\
aqi

------------------------------------------------------------------------

# Summary

The Atmos panel converts real atmospheric chemistry data into a
**readable environmental dashboard** that reveals:

-   particulate pollution
-   photochemical smog
-   combustion emissions
-   atmospheric chemistry balance

All while maintaining the visual language of the Tri‑HUD system.
