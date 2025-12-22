# 3-Stage Elevator System (HCS12) — COE324 Microprocessors Lab

A complete **3-floor elevator controller** implemented in **HCS12 assembly**, featuring **interrupt-driven button polling (MCCNT underflow ISR)**, **LCD status messages**, **direction LEDs**, **door open sequence with buzzer (PWM)**, and an **overweight safety mode using a potentiometer (ATD)**. :contentReference[oaicite:1]{index=1}

## Project Overview

This project simulates a real elevator behavior for **GF, F1, F2**:
- Internal and external floor requests are captured **periodically in the background** using the **MCCNT underflow interrupt**.
- The main loop decides motion direction, moves **one floor at a time**, updates the LCD, and handles arrivals.
- A potentiometer acts as a **weight sensor**. If overweight is detected, the elevator **stops all movement** and keeps the “door open” indication active until the load is safe again. :contentReference[oaicite:2]{index=2}

## Features

### ✅ Interrupt-driven request capture (MCCNT Underflow ISR)
- Buttons are read inside the ISR and stored as a **bitmask** of requested floors.
- This keeps the system responsive **even while the elevator is moving**. :contentReference[oaicite:3]{index=3}

### ✅ Correct request ordering
- If multiple requests exist **above** the current floor → serve in **ascending** order.
- If multiple requests exist **below** the current floor → serve in **descending** order. :contentReference[oaicite:4]{index=4}

### ✅ Visual and audio feedback
- **Green LED (PT7)** blinks while moving up.
- **Yellow LED (PT6)** blinks while moving down.
- **Red LED (PT5)** blinks during door open / alarm mode.
- **Buzzer via PWM4** plays a “door sound” on arrival and a steady tone in overweight mode. :contentReference[oaicite:5]{index=5}

### ✅ LCD UI
- Shows initial “HELLO” then current floor.
- Shows “GOING UP” / “GOING DOWN”.
- Displays current floor on arrival. :contentReference[oaicite:6]{index=6}

### ✅ Overweight protection (ATD + Potentiometer)
- If weight exceeds a threshold:
  - Elevator movement is blocked.
  - Red LED keeps blinking.
  - Buzzer alarm stays active until weight returns to normal. :contentReference[oaicite:7]{index=7}

## Hardware Mapping (Pins)

### Push Buttons (PORTA)
- Internal floor buttons:
  - PB3 → **PA2**
  - PB4 → **PA3**
  - PB5 → **PA4**
- External floor buttons:
  - PB6 → **PA5**
  - PB7 → **PA6**
  - PB8 → **PA7** :contentReference[oaicite:8]{index=8}

### LEDs (PORTT)
- Green (Up)  → **PT7**
- Yellow (Down) → **PT6**
- Red (Door/Alarm) → **PT5** :contentReference[oaicite:9]{index=9}

### Buzzer
- Connected to **PWM4 output** :contentReference[oaicite:10]{index=10}

### Weight Sensor
- Potentiometer read via **ATD** (ADC) in continuous conversion mode (as configured in the project). :contentReference[oaicite:11]{index=11}

## How It Works (High-Level)

1. **Startup**
   - Initialize LCD (SPI), GPIO, ATD, PWM (disabled initially), and MCCNT.
   - Display “HELLO” then initial floor (GF). :contentReference[oaicite:12]{index=12}

2. **Background Task (ISR)**
   - MCCNT underflow triggers `myISR`.
   - Reads PORTA button states, converts them to a floor-request bitmask, merges into `requestedFloors`. :contentReference[oaicite:13]{index=13}

3. **Main Loop**
   - **Overweight check has highest priority**: if overweight → alarm mode & no movement.
   - If no requests → idle.
   - If current floor is requested → door open sequence + clear that floor request.
   - Else choose direction and move one floor per cycle (GOUP/GODOWN). :contentReference[oaicite:14]{index=14}


## Build & Run (CodeWarrior)

1. Open the project in **Freescale CodeWarrior for HCS12**.
2. Build the project.
3. Connect the HCS12 board and start **Debug/Download**.
4. Verify:
   - Press any internal/external floor button → request should be registered.
   - Elevator moves one floor at a time with correct LED + LCD direction.
   - On arrival → red LED + door sound + floor display.
   - Turn potentiometer past threshold → movement blocked + alarm until safe. :contentReference[oaicite:15]{index=15}

## Testing Notes (What we validated)

- Requests are always captured correctly through the interrupt routine.
- Movement direction and floor-by-floor stepping are consistent.
- Arrival sequence clears requests correctly.
- Multiple simultaneous requests are served in correct priority order.
- Overweight mode blocks motion until the load returns to normal. :contentReference[oaicite:16]{index=16}

## Team

- Dana Hachem  
- Danny Bukarroum  
- Mahdi Zein Al Din  
- Patrick Saliba :contentReference[oaicite:17]{index=17}

## License
For academic use in COE324. Follow LAU academic integrity rules.

