# FPGA-Based CNN Convolution Accelerator — Complete Project Explanation

## WHAT IS THIS PROJECT?

You built a **hardware accelerator** that performs the convolution operation of a CNN (Convolutional Neural Network) on an **FPGA chip** instead of a CPU or GPU. It runs on the **Basys3 board** (Xilinx Artix-7 XC7A35T FPGA) at **100 MHz**.

**In one sentence:** You take an 8-bit grayscale image (32×32 pixels), convolve it with a 5×5 kernel using 25 parallel hardware multipliers (DSP slices), pass the result through ReLU activation and max-pooling — all in a streaming hardware pipeline that produces one output per clock cycle.

---

## WHY DOES THIS MATTER?

| Problem | Your Solution |
|---------|--------------|
| CNN convolution needs 25 multiplications + 24 additions **per output pixel** | You do all 25 multiplications **simultaneously** in one clock cycle using 25 DSP48 hardware blocks |
| CPUs do this serially → slow, high power | FPGA does this in parallel → fast, low power |
| GPUs are fast but power-hungry (50-300W) | Your FPGA design uses a fraction of a watt |
| Most FPGA accelerators target expensive boards ($1000+) | You target the Basys3 board (~$150), proving it works on cheap hardware |

---

## THE BIG PICTURE — DATA FLOW

```
Input Pixels (8-bit) ──→ Sliding Window ──→ 25 DSP Multipliers ──→ Adder Tree ──→ ReLU ──→ Max Pool ──→ Output
       ↑                    (5×5 grid)         (parallel)          (5 levels)    (clip <0)  (pick max)
    Switches                                      ↑
    on board                              Weight BRAM
                                         (25 kernel coefficients)
```

**Every clock cycle**, a new pixel enters → the window shifts → 25 products are computed → they're summed → ReLU'd → pooled. It's like a factory assembly line — each stage processes a different pixel simultaneously.

---

## ARCHITECTURE — THE DESIGN DECISIONS

### System-Level Architecture

The accelerator follows a **streaming pipelined dataflow architecture**. This means:
- Data flows in one direction only (input → output), like water through a pipe
- There are NO large intermediate buffers — each stage passes data directly to the next
- Every stage works on a **different pixel** at the same time (parallelism in time)
- The 25 DSP multipliers work on the **same pixel** simultaneously (parallelism in space)

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                        BASYS3 BOARD (basys3_top.v)                               │
│                                                                                  │
│   SW[7:0] ──→ ┌──────────────────────────────────────────────────┐ ──→ LED[15:0]│
│   btnC ────→  │              CNN CORE (cnn_top.v)                 │              │
│   clk(W5) ─→  │                                                  │              │
│               │  ┌───────┐   ┌────────┐   ┌───────┐   ┌──────┐ │              │
│               │  │Input  │──→│Sliding │──→│Conv   │──→│ReLU  │ │              │
│               │  │Layer  │   │Window  │   │5x5    │   │      │ │              │
│               │  └───────┘   └────────┘   └───────┘   └──┬───┘ │              │
│               │                              ↑             │      │              │
│               │                     ┌────────┘             ↓      │              │
│               │                     │Weight          ┌──────┐    │              │
│               │                     │BRAM            │Max   │    │              │
│               │                     │(25 values)     │Pool  │    │              │
│               │                     └────────┘       └──────┘    │              │
│               └──────────────────────────────────────────────────┘              │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### Architecture Hierarchy (2 Levels)

```
Level 1: basys3_top.v (Board-level I/O mapping)
    │
    └── Level 2: cnn_top.v (CNN Processing Core)
            │
            ├── input_layer       → Generates valid signal + pixel buffering
            ├── weight_bram       → Stores 25 kernel weights in BRAM
            ├── sliding_window    → Creates 5×5 overlapping windows
            ├── conv5x5           → 25 DSP multipliers + 5-stage adder tree
            ├── relu              → Clips negatives to zero
            └── max_pool          → Picks max of every 2 consecutive values
```

### Why This Architecture? — The 7 Design Principles

| # | Principle | What It Means | Why It Matters |
|---|-----------|---------------|----------------|
| 1 | **On-chip only** | No external RAM access | Eliminates memory bottleneck |
| 2 | **DSP-mapped arithmetic** | Multipliers on DSP48, NOT LUTs | LUTs free for control; DSPs are faster |
| 3 | **Streaming dataflow** | No intermediate feature-map storage | Saves BRAM; reduces latency |
| 4 | **Modular decomposition** | Each block testable independently | Easier debug; reusable modules |
| 5 | **Pipelined execution** | Registers between every stage | Short critical paths → timing closure |
| 6 | **BRAM weight storage** | Kernel in dedicated memory block | Zero-latency access; no LUT waste |
| 7 | **Low resource budget** | Fits on Artix-7 XC7A35T with headroom | Proves viability on cheap hardware |

### Three Types of Parallelism Used

```
1. SPATIAL PARALLELISM (within one clock cycle):
   ┌─────┐ ┌─────┐ ┌─────┐       ┌─────┐
   │DSP 0│ │DSP 1│ │DSP 2│ . . . │DSP24│   ← 25 multiplications AT ONCE
   └─────┘ └─────┘ └─────┘       └─────┘

2. TEMPORAL PARALLELISM (pipelining across cycles):
   Cycle N:   [Pixel A in Window] [Pixel B in Multiply] [Pixel C in Adder] [Pixel D in ReLU]
   Cycle N+1: [Pixel B in Window] [Pixel C in Multiply] [Pixel D in Adder] [Pixel E in ReLU]
   → Different stages process different data simultaneously

3. DATA REUSE (sliding window):
   Pixel P5 is used in window positions [0],[1],[2],[3],[4] across 5 consecutive cycles
   → Read once from input, reused 5+ times via shift register
```

### Pipeline Timing Diagram

```
Clock:     |  1  |  2  |  3  |  4  |  5  |  6  |  7  |  8  |  9  |
           ┌─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┐
Window:    │ P0  │ P1  │ P2  │ P3  │ P4  │ P5  │ P6  │ P7  │ P8  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Multiply:  │     │ P0  │ P1  │ P2  │ P3  │ P4  │ P5  │ P6  │ P7  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Adder S1:  │     │     │ P0  │ P1  │ P2  │ P3  │ P4  │ P5  │ P6  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Adder S2:  │     │     │     │ P0  │ P1  │ P2  │ P3  │ P4  │ P5  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Adder S3:  │     │     │     │     │ P0  │ P1  │ P2  │ P3  │ P4  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Adder S4:  │     │     │     │     │     │ P0  │ P1  │ P2  │ P3  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Adder S5:  │     │     │     │     │     │     │ P0  │ P1  │ P2  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
ReLU:      │     │     │     │     │     │     │     │ P0  │ P1  │
           ├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┤
Pool:      │     │     │     │     │     │     │     │     │ P0  │
           └─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┘
                                                              ↑
                                                    First valid output
                                                    (8 cycle latency)
```

After the initial 8-cycle fill, **one new output emerges every clock cycle** regardless of the total latency.

### Convolution Math Being Computed

For a 32×32 image with 5×5 kernel (stride=1, no padding):

```
Output size = (32 - 5 + 1) × (32 - 5 + 1) = 28 × 28 = 784 output pixels

For each output pixel Y(i,j):
    Y(i,j) = Σ Σ X(i+m, j+n) × W(m,n)    where m,n ∈ [0,4]
            m n

    = X(i,j)×W(0,0) + X(i,j+1)×W(0,1) + ... + X(i+4,j+4)×W(4,4)
    = 25 multiplications + 24 additions = 49 operations per output pixel

Total operations = 784 × 49 = 38,416 operations per frame
At 100 MHz, 1 output/cycle → 784 cycles = 7.84 μs per frame
```

### FSM Control Flow

```
         ┌──────────┐
    ┌───→│   IDLE   │ (all disabled, wait for reset release)
    │    └────┬─────┘
    │         │ rst deasserted
    │         ↓
    │    ┌──────────────┐
    │    │ LOAD_WEIGHTS │ (read BRAM addr 0→24, store in register array)
    │    │              │ weight_addr increments each cycle
    │    └────┬─────────┘
    │         │ weight_addr == 24 → weights_ready = 1
    │         ↓
    │    ┌──────────────┐
    │    │   PROCESS    │ (enable_pipeline = HIGH)
    │    │              │ pixels stream in, window shifts,
    │    │              │ DSPs multiply, adder tree sums,
    │    │              │ ReLU clips, pool outputs
    │    └────┬─────────┘
    │         │ all 784 outputs produced
    │         ↓
    │    ┌──────────────┐
    └────│    DONE      │ (valid_out goes low, pipeline idle)
         └──────────────┘
```

### Memory Architecture

```
┌─────────────────────────────────────────────────────┐
│              ON-CHIP MEMORY MAP                       │
├─────────────────────────────────────────────────────┤
│                                                      │
│  BRAM (0.5 tile = 18 Kbit):                         │
│  ┌─────────────────────────────────┐                │
│  │ Addr 0:  W(0,0) = 8'd1         │                │
│  │ Addr 1:  W(0,1) = 8'd1         │                │
│  │ Addr 2:  W(0,2) = 8'd1         │  ← Kernel     │
│  │ ...                             │     Weights    │
│  │ Addr 24: W(4,4) = 8'd1         │                │
│  └─────────────────────────────────┘                │
│                                                      │
│  Registers (distributed):                            │
│  ┌─────────────────────────────────┐                │
│  │ weights[0:24] — loaded from BRAM│ ← Working copy│
│  │ window[0:24]  — shift register  │ ← Pixel window│
│  │ s0-s11, t0-t5, u0-u2, v0-v1    │ ← Adder pipe  │
│  │ buffer (max_pool)               │ ← Pool state  │
│  └─────────────────────────────────┘                │
│                                                      │
│  NO external DDR/SRAM access needed!                │
└─────────────────────────────────────────────────────┘
```

### Signal Width Progression Through Pipeline

```
pixel_in      [7:0]   8-bit unsigned   (0 to 255)
     │
     ↓
window taps   [7:0]   8-bit unsigned   (25 of them)
     │
     ↓
DSP products  [15:0]  16-bit unsigned  (8×8 = max 65,025)
     │
     ↓
adder stages  [31:0]  32-bit (accumulation grows bit-width)
     │
     ↓
conv result   [31:0]  32-bit signed    (max = 25×255×255 = 1,628,625)
     │
     ↓
relu output   [31:0]  32-bit signed    (negatives → 0)
     │
     ↓
pool output   [31:0]  32-bit signed    (max of pair)
     │
     ↓
LED display   [14:0]  15-bit (lower bits shown on board LEDs)
```

---

## IMPLEMENTATION — HOW THE ARCHITECTURE BECOMES HARDWARE

### Implementation Tool & Flow

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│ Verilog RTL  │────→│   Vivado     │────→│   Place &    │────→│  Bitstream   │
│ (.v files)   │     │  Synthesis   │     │    Route     │     │ Generation   │
└──────────────┘     └──────────────┘     └──────────────┘     └──────────────┘
                           │                     │                      │
                     Maps to LUTs,         Physical wire        .bit file
                     DSPs, BRAM           routing on chip       for programming
```

**Tool:** Xilinx Vivado 2024.2
**Language:** Verilog HDL
**Target:** xc7a35tcpg236-1 (Artix-7 on Basys3)
**Clock constraint:** 100 MHz (10 ns period) specified in XDC file

### Implementation Detail 1 — DSP48E1 Mapping

**The Problem:** Vivado's synthesizer might implement `a * b` using LUTs (slow, area-hungry) instead of dedicated DSP blocks.

**The Solution — Synthesis Attribute:**
```verilog
(* use_dsp = "yes" *) wire [15:0] m0 = w0 * k0;
```

**What happens during synthesis:**
```
WITHOUT attribute:                    WITH attribute:
┌────────────────────┐               ┌────────────────────┐
│  w0[7:0]           │               │  w0[7:0] → DSP48   │
│     │              │               │           A-port    │
│  [LUT][LUT][LUT]   │               │                    │
│  [LUT][LUT][LUT]   │               │  k0[7:0] → DSP48   │
│  [LUT][LUT][LUT]   │               │           B-port    │
│     │              │               │                    │
│  m0[15:0]          │               │  m0[15:0] ← P-port │
│                    │               │                    │
│  ~36 LUTs used     │               │  0 LUTs used       │
│  Multi-level delay │               │  1-cycle latency   │
└────────────────────┘               └────────────────────┘
```

**Impact:** 25 multipliers × ~36 LUTs = ~900 LUTs saved. Critical path through LUT chains eliminated.

### Implementation Detail 2 — BRAM Inference

**The Problem:** A small array of 25 bytes could be implemented as distributed RAM (using LUTs) which is faster but wastes LUT resources.

**The Solution:**
```verilog
(* ram_style = "block" *) reg [7:0] mem [0:24];
```

**What happens:**
- Vivado allocates half of one 36Kb BRAM tile (only 25 bytes used of 2048 available)
- Read is synchronous: address on cycle N → data available on cycle N+1
- Dedicated read/write ports — no routing congestion with LUT fabric

### Implementation Detail 3 — Reset Strategy

**Every single register** in the design has an explicit synchronous reset:
```verilog
always @(posedge clk or posedge rst) begin
    if (rst) begin
        s0 <= 0; s1 <= 0; s2 <= 0; ...  // ALL zeroed
    end else if (en) begin
        s0 <= m0 + m1;  // Normal operation
    end
end
```

**Why this matters:** Without reset, simulation shows `X` (unknown) propagating through the adder tree. In real hardware, registers power up in a random state. The reset ensures a clean, deterministic start.

### Implementation Detail 4 — The XDC Constraints File

The `.xdc` file tells Vivado **which physical FPGA pin** connects to which signal:

```tcl
# Clock: 100 MHz oscillator on pin W5
set_property -dict {PACKAGE_PIN W5 IOSTANDARD LVCMOS33} [get_ports clk]
create_clock -period 10.000 -name sys_clk_pin [get_ports clk]

# Reset: Center button on pin U18
set_property -dict {PACKAGE_PIN U18 IOSTANDARD LVCMOS33} [get_ports btnC]

# Pixel input: Switches on pins V17-W13
set_property -dict {PACKAGE_PIN V17 IOSTANDARD LVCMOS33} [get_ports {sw[0]}]
...

# Output: LEDs on pins U16-L1
set_property -dict {PACKAGE_PIN U16 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
...
```

**Key constraint:** `create_clock -period 10.000` → tells timing analyzer "this clock is 100 MHz, check all paths against 10 ns"

### Implementation Detail 5 — Reset Synchronizer (Metastability Prevention)

```verilog
reg rst_ff1, rst;
always @(posedge clk or posedge btnC) begin
    if (btnC) begin
        rst_ff1 <= 1'b1;   // Stage 1 captures async button
        rst     <= 1'b1;   // Stage 2 propagates
    end else begin
        rst_ff1 <= 1'b0;   // Stage 1 deasserts
        rst     <= rst_ff1; // Stage 2 follows ONE cycle later (sync release)
    end
end
```

**The problem being solved:**
```
btnC (async) ─────────┐
                      │ Could arrive at ANY time relative to clock edge
clk  ─────┐──────────┼────
           │          │
           ↓          ↓
     If btnC changes within setup/hold window of FF → METASTABILITY
     FF output could be 0, 1, or oscillate unpredictably
```

**Two-stage synchronizer guarantees** the reset signal reaching the CNN core is always clean and aligned to the clock edge.

### Implementation Detail 6 — Pipeline Enable Gating

```verilog
wire enable_pipeline = conv_valid && weights_ready;
```

This single wire controls the **entire downstream pipeline**:
- `sliding_window` only shifts when `en = enable_pipeline`
- `conv5x5` only computes when `en = enable_pipeline`
- If either condition is false, the pipeline **freezes** — no spurious outputs

**Timing of enable assertion:**
```
Cycle 0:    rst HIGH → everything zeroed
Cycle 1:    rst LOW → weight loading begins
Cycle 2-25: weights[0] through weights[24] loaded from BRAM
Cycle 26:   weights_ready = 1, enable_pipeline = 1
Cycle 27+:  Pipeline actively processing pixels
```

### Implementation Detail 7 — Adder Tree Pipeline Registers

Each adder tree stage is a **separate `always @(posedge clk)` block**:

```verilog
// STAGE 1: 24 products → 12 sums (registered)
always @(posedge clk) begin
    if (en) begin
        s0  <= m0  + m1;    // Takes ~2ns combinational
        s1  <= m2  + m3;
        ...
    end
end
// REGISTER BOUNDARY ← signal stored in flip-flop, path "resets"

// STAGE 2: 12 sums → 6 sums (registered)
always @(posedge clk) begin
    if (en) begin
        t0 <= s0 + s1;     // Takes ~2ns combinational
        ...
    end
end
// REGISTER BOUNDARY
```

**What timing analysis sees:**
- Path from `m0` to `s0` register = 1 adder delay ≈ 2 ns (within 10 ns ✓)
- Path from `s0` register to `t0` register = 1 adder delay ≈ 2 ns (within 10 ns ✓)
- **NOT** a path from `m0` all the way to `result` = would be 5 adder delays ≈ 10+ ns (would FAIL)

The registers **break** the combinational path so timing analysis only checks one stage at a time.

### Synthesis & Implementation Results

```
┌─────────────────────────────────────────────────────────────────┐
│                    VIVADO REPORTS SUMMARY                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  SYNTHESIS:                                                      │
│  • All 25 multipliers inferred as DSP48E1 ✓                    │
│  • BRAM inferred for weight_bram ✓                              │
│  • No latches inferred ✓                                        │
│  • No combinational loops ✓                                     │
│                                                                  │
│  IMPLEMENTATION (Place & Route):                                 │
│  • WNS = +2.109 ns (setup timing MET)                          │
│  • WHS = +0.145 ns (hold timing MET)                           │
│  • Failing endpoints: 0 / 1965                                  │
│  • All I/O pins successfully placed                             │
│                                                                  │
│  BITSTREAM:                                                      │
│  • Generated successfully (basys3_top.bit)                      │
│  • No DRC errors                                                │
│  • Ready for board programming via Vivado Hardware Manager      │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## MODULE-BY-MODULE BREAKDOWN

### 1. `basys3_top.v` — The Board Wrapper

**What it does:** Connects your CNN design to the physical Basys3 board hardware.

**Key connections:**
- **100 MHz clock** (pin W5) → drives the entire design
- **8 slide switches** (SW[7:0]) → you set these to feed pixel values (0-255)
- **Center push button** (btnC) → resets the entire pipeline
- **16 LEDs** → LED[0] = "output is valid", LED[15:1] = lower 15 bits of result

**Important detail — Reset Synchronizer:**
```verilog
// Two-stage synchronizer prevents metastability
reg rst_ff1, rst;
always @(posedge clk or posedge btnC) begin
    if (btnC) begin rst_ff1 <= 1; rst <= 1; end
    else begin rst_ff1 <= 0; rst <= rst_ff1; end
end
```
The button is asynchronous (pressed at any time). This circuit safely converts it to a synchronous reset. Without this, the FPGA could enter an unpredictable state (metastability).

---

### 2. `cnn_top.v` — The Brain (Top-Level Integration)

**What it does:** Connects all CNN processing modules together. This is the main orchestrator.

**The processing pipeline it builds:**

```
pixel_in → input_layer → (conv_valid signal)
                              ↓
         weight_bram → weights[0:24] loaded into register array
                              ↓
         enable_pipeline = conv_valid AND weights_ready
                              ↓
         sliding_window_bram_row → 25 window taps (w0-w24)
                              ↓
         conv5x5 → 32-bit convolution result
                              ↓
         relu → clipped result (negatives → 0)
                              ↓
         max_pool → pooled output + valid flag
```

**Critical control logic — Weight Loading:**
```verilog
// Weights are loaded FIRST, before any processing starts
always @(posedge clk or posedge rst) begin
    if (rst) begin
        weight_addr <= 0;
        weights_ready <= 0;
    end
    else if (!weights_ready && weight_valid) begin
        weights[weight_addr] <= weight_data;   // Store each weight
        weight_addr <= weight_addr + 1;         // Next address
        if (weight_addr == 5'd24)
            weights_ready <= 1;                 // All 25 loaded!
    end
end
```

**Why this matters:** The pipeline CANNOT start processing pixels until all 25 kernel weights are loaded from BRAM. The `enable_pipeline` signal is `conv_valid AND weights_ready` — both must be true. This prevents garbage outputs from partially loaded weights (a real bug that was caught and fixed during development).

---

### 3. `weight_bram.v` — Kernel Weight Storage

**What it does:** Stores the 25 kernel weights (5×5) in Block RAM.

**Key code:**
```verilog
(* ram_style = "block" *) reg [7:0] mem [0:24];  // Forces Vivado to use BRAM
initial begin
    for (i = 0; i < 25; i = i + 1)
        mem[i] = 8'd1;  // All weights initialized to 1
end
```

**What to understand:**
- The `(* ram_style = "block" *)` attribute tells Vivado: "Use a dedicated BRAM tile, NOT LUTs"
- BRAM reads are synchronous (registered) → data arrives 1 clock cycle after address is set
- Currently all weights = 1. In a real system, these would be trained CNN weights
- Uses only **0.5 BRAM tiles** (1% of available) — a half-tile is enough for 25 bytes

**Why BRAM instead of distributed RAM (LUTs)?**
- BRAM has dedicated read/write ports — no extra LUT usage
- Registered output → no combinational delay on read path
- Keeps all weights on-chip → zero external memory traffic

---

### 4. `sliding_window_bram_row.v` — The Sliding Window Generator

**What it does:** Creates overlapping 5×5 pixel windows from the incoming pixel stream.

**How it works:**
```verilog
reg [7:0] window [0:24];  // 25-element shift register

always @(posedge clk) begin
    if (en) begin
        // Shift everything right by one position
        for (i = 24; i > 0; i = i - 1)
            window[i] <= window[i-1];
        
        // New pixel enters at position 0
        window[0] <= pixel_in;
        
        // Output all 25 taps simultaneously
        {w0,w1,...,w24} <= {window[0],window[1],...,window[24]};
    end
end
```

**Visualize it like this (for a 5×5 window on a row of pixels):**
```
Time 0: [P0][P1][P2][P3][P4] ... ← first valid window
Time 1: [P1][P2][P3][P4][P5] ... ← window slides right by 1
Time 2: [P2][P3][P4][P5][P6] ... ← and so on
```

**Key insight — Data Reuse:** Each pixel participates in up to 25 different windows. Instead of re-reading it 25 times from memory, the shift register keeps it alive as it slides through. This is the fundamental trick that makes hardware convolution efficient.

**25 taps = 25 simultaneous outputs** → fed directly to the 25 DSP multipliers.

---

### 5. `conv5x5.v` — The Convolution Engine (THE CORE)

**What it does:** Computes Y = Σ(pixel × weight) for all 25 elements of the 5×5 window.

**This is the most important module. It has three parts:**

#### Part A — 25 Parallel DSP Multipliers
```verilog
(* use_dsp = "yes" *) wire [15:0] m0  = w0  * k0;
(* use_dsp = "yes" *) wire [15:0] m1  = w1  * k1;
...
(* use_dsp = "yes" *) wire [15:0] m24 = w24 * k24;
```

- `(* use_dsp = "yes" *)` → Forces Vivado to map each multiply onto a **DSP48E1 hardware block**, NOT LUT logic
- 8-bit × 8-bit = 16-bit product
- All 25 happen **at the same time** in **one clock cycle**
- Uses 25 of 90 available DSP slices (27.78%)

**Without the `use_dsp` attribute:** Vivado might use ~900 LUTs for multiplication → slower, more area, worse timing.

#### Part B — Balanced Binary Adder Tree (5 Pipeline Stages)

This is where the 25 products are summed down to one result:

```
STAGE 1 (12 adders):  m0+m1  m2+m3  m4+m5  m6+m7  m8+m9  m10+m11  m12+m13  m14+m15  m16+m17  m18+m19  m20+m21  m22+m23
                       s0     s1     s2     s3     s4      s5       s6       s7       s8       s9       s10      s11

STAGE 2 (6 adders):   s0+s1  s2+s3  s4+s5  s6+s7  s8+s9  s10+s11
                       t0     t1     t2     t3     t4      t5

STAGE 3 (3 adders):   t0+t1  t2+t3  t4+t5
                       u0     u1     u2

STAGE 4 (2 adders):   u0+u1  u2+m24 ← m24 (the 25th product) joins here
                       v0     v1

STAGE 5 (final):      v0+v1 = RESULT
```

**Why not just add all 25 in a chain?**
- Chain of 24 adders = 24 gate delays = **>12 ns** → exceeds 10 ns clock period → TIMING FAILURE
- Balanced tree = only 5 levels deep = ~5 gate delays → **well under 10 ns** → timing passes
- Each stage is **registered** (`always @(posedge clk)`) → pipeline isolation

**This was the #1 design challenge.** The original flat adder chain caused negative WNS (timing violation). The balanced tree fixed it, achieving WNS = +2.109 ns.

#### Part C — Pipeline Latency

The convolution engine adds **5 clock cycles of latency** (one per adder tree stage). But after the initial fill, it produces **one new result every single clock cycle** — this is the power of pipelining.

---

### 6. `relu.v` — ReLU Activation

**What it does:** `output = max(0, input)`

```verilog
always @(*) begin
    if (in > 0)
        out = in;
    else
        out = 32'b0;  // Negative values → zero
end
```

**Key points:**
- **Purely combinational** (no clock, no registers) → zero latency
- Checks the MSB (sign bit) of the 32-bit signed integer
- Uses only a comparator and a mux → negligible LUT usage, zero DSP usage
- This is why ReLU is the standard activation in CNN hardware — sigmoid/tanh would need multipliers

---

### 7. `max_pool.v` — Max Pooling

**What it does:** Takes pairs of consecutive ReLU outputs, outputs the larger one.

```verilog
reg toggle;  // Alternates between 0 and 1

if (toggle == 0) begin
    buffer <= in_pixel;    // Store first sample
    valid_out <= 0;         // Not ready yet
    toggle <= 1;
end else begin
    if (in_pixel > buffer)
        max_out <= in_pixel;  // Second sample wins
    else
        max_out <= buffer;    // First sample wins
    valid_out <= 1;           // Output ready!
    toggle <= 0;
end
```

**What this achieves:**
- **Halves** the output data rate (2 inputs → 1 output)
- Preserves the strongest feature (max value) in each pair
- Adds spatial invariance — the CNN becomes less sensitive to small shifts

---

### 8. `controller.v` — FSM Controller

**What it does:** A simple 3-state FSM that sequences operations.

```
State 0 (IDLE)    → Wait for start signal
State 1 (CONV1)   → Enable first convolution
State 2 (CONV2)   → Enable second convolution, then set done
```

**Note:** In the actual deployed design (`cnn_top.v`), the control logic is built directly into `cnn_top` using the `weights_ready` flag and `enable_pipeline` signal, rather than using this separate controller module. This module was part of an earlier design iteration.

---

### 9. `input_layer.v` — Input Processing

**What it does:** Instantiates a sliding window and two convolution engines (conv1 + conv2), sums their outputs.

**Note:** In the final `cnn_top.v` integration, this module is used only for its `valid_out` signal. The actual convolution is done by the dedicated `conv5x5` instance in `cnn_top.v` with BRAM-loaded weights.

---

### 10. `tb_cnn.v` — Testbench

**What it does:** Simulates the entire design.

```
1. Assert reset for 20ns
2. Release reset
3. Wait 200ns for BRAM weights to load (25 clock cycles)
4. Feed 200 pixels with values 0, 1, 2, ..., 199
5. Wait 200ns for pipeline to flush
6. Observe outputs
```

**What to check in simulation:**
- After reset, no X (unknown) values should appear
- `valid_out` should go high after pipeline fill latency
- Output values should be non-zero (since weights=1, output = sum of 25 window pixels)

---

## HOW DATA FLOWS — STEP BY STEP EXAMPLE

**Setup:** All 25 kernel weights = 1 (from BRAM). Input pixels: 0, 1, 2, 3, ...

**Step 1 — Weight Loading (first 25 clock cycles after reset)**
```
Cycle 1:  weight_addr=0, loads mem[0]=1 into weights[0]
Cycle 2:  weight_addr=1, loads mem[1]=1 into weights[1]
...
Cycle 25: weight_addr=24, loads mem[24]=1 into weights[24]
          weights_ready goes HIGH
          enable_pipeline activates
```

**Step 2 — Sliding Window Fills (next ~132 cycles)**
```
Pixels stream in: 0, 1, 2, 3, 4, 5, ...
Window shift register fills up
After 132 pixels, the first valid 5×5 window is formed
```

**Step 3 — Convolution (every cycle after fill)**
```
Window contains: [P0, P1, P2, P3, P4, P5, ..., P24]
Since all weights = 1:
    Result = P0×1 + P1×1 + ... + P24×1 = P0 + P1 + ... + P24
    = sum of 25 consecutive pixel values
```

**Step 4 — ReLU**
```
If sum > 0 → pass through (always true for positive pixels)
If sum ≤ 0 → output 0
```

**Step 5 — Max Pooling**
```
Take consecutive pairs of ReLU outputs
Output the larger one
```

---

## FPGA RESULTS SUMMARY

| Metric | Value | Meaning |
|--------|-------|---------|
| **LUTs** | 303 / 20,800 (1.46%) | Almost no general logic used — arithmetic is on DSPs |
| **Registers** | 448 / 41,600 (1.08%) | Pipeline registers for 5 adder stages + control |
| **DSP48 Slices** | 25 / 90 (27.78%) | One per multiplication — the intentional design choice |
| **BRAM** | 0.5 / 50 (1.00%) | Half a tile for 25 weights |
| **WNS** | +2.109 ns | Timing passes with 21% margin |
| **Max Frequency** | 126.7 MHz | Could run faster than the 100 MHz target |
| **Throughput** | 6.2 GOP/s | 49 operations/output × 126.7M outputs/sec |

---

## DESIGN CHALLENGES & HOW THEY WERE SOLVED

### Challenge 1: Timing Violation (Most Critical)
- **Problem:** Flat 25-to-1 adder chain → 24 adder delays → >12 ns → clock period is 10 ns → FAIL
- **Solution:** Balanced binary adder tree → 5 levels only → ~5 delays → WNS = +2.109 ns

### Challenge 2: Premature Processing
- **Problem:** Pipeline started before all 25 weights were loaded → garbage output
- **Solution:** `weights_ready` flag + `enable_pipeline = conv_valid AND weights_ready`

### Challenge 3: Unknown (X) State Propagation
- **Problem:** Uninitialized registers showed X at time zero, contaminating outputs
- **Solution:** Synchronous reset on every register: `if (rst) begin s0<=0; ... end`

### Challenge 4: LUT-Based Multiplication
- **Problem:** Without `use_dsp` attribute, Vivado used ~900 LUTs for multipliers
- **Solution:** Added `(* use_dsp = "yes" *)` → forced DSP48 mapping → LUTs dropped to 303

---

## KEY TERMS FOR PRESENTATION

| Term | Simple Explanation |
|------|-------------------|
| **DSP48E1** | A dedicated hardware multiply-add block inside the FPGA. Faster than using LUTs for math |
| **BRAM** | Block RAM — dedicated memory blocks inside the FPGA. Faster than external RAM |
| **LUT** | Look-Up Table — the basic logic building block of an FPGA. Can implement any 6-input function |
| **WNS** | Worst Negative Slack — timing margin. Positive = passes. Negative = fails |
| **Pipelining** | Breaking a long operation into stages with registers between them. Increases throughput |
| **Adder Tree** | Hierarchical structure to add many numbers. Reduces delay from O(n) to O(log n) |
| **Sliding Window** | Shift register that creates overlapping regions of the input image for convolution |
| **ReLU** | max(0, x). Sets negative values to zero. Trivial in hardware (just check sign bit) |
| **Max Pooling** | Take the maximum of consecutive values. Reduces data volume, adds translation invariance |
| **Metastability** | Unpredictable state when an async signal is sampled at the clock edge. Solved by synchronizers |

---

## PRESENTATION FLOW (SUGGESTED)

1. **Problem:** CNNs need billions of MACs. CPUs are slow. GPUs are power-hungry.
2. **Solution:** FPGA gives you custom parallel hardware at low power.
3. **Architecture:** Show the data flow diagram (pixel → window → DSP → adder tree → ReLU → pool)
4. **Key Innovation:** 25 parallel DSP multipliers + balanced adder tree = timing closure at 100 MHz
5. **Implementation:** Verilog HDL, Vivado 2024.2, Basys3 board
6. **Results:** 1.46% LUTs, 27.78% DSPs, WNS = +2.109 ns, 6.2 GOP/s
7. **Conclusion:** Compact FPGA CAN do CNN acceleration. Modular design allows easy extension.

---

## POTENTIAL VIVA/INTERVIEW QUESTIONS & ANSWERS

**Q: Why FPGA and not GPU?**
A: FPGAs consume far less power (fraction of a watt vs 50-300W for GPU), can be customized to the exact CNN structure, and are suitable for edge deployment where power budgets are tight.

**Q: Why 25 DSP slices? Why not time-multiplex with fewer?**
A: A 5×5 kernel has exactly 25 products. Using 25 DSPs computes all in 1 cycle. Time-multiplexing would need 25 cycles per output, reducing throughput by 25×.

**Q: What does the `use_dsp` attribute do?**
A: It tells Vivado's synthesizer to map multiplication operations onto dedicated DSP48E1 hardware blocks instead of implementing them using general-purpose LUT logic. This saves ~900 LUTs and improves timing.

**Q: Why is the adder tree balanced?**
A: A flat chain of 24 adders has critical path = 24 adder delays ≈ 12+ ns, exceeding the 10 ns clock period. A balanced tree has depth = ⌈log₂(25)⌉ = 5, so critical path ≈ 5 adder delays ≈ 5 ns, easily meeting timing.

**Q: How does the sliding window work?**
A: It's a 25-element shift register. Each clock cycle, all elements shift right by one position and a new pixel enters at position 0. The 25 current values form the 5×5 convolution window.

**Q: What is WNS and why is 2.109 ns good?**
A: WNS = Worst Negative Slack. It's the timing margin of the slowest path. A 10 ns clock period minus 7.891 ns actual path delay = 2.109 ns slack. Positive means all paths meet timing. The 21% margin provides robustness against PVT variations.

**Q: What are the limitations?**
A: Single-layer only (no multi-layer chaining), fixed kernel size (5×5), no training capability, weights are hardcoded (all 1s), no external memory interface.

**Q: How would you extend this?**
A: Add inter-layer FIFOs for multi-layer CNN, add AXI4-Lite for dynamic weight loading, add UART/camera interface for real image input, explore 4-bit quantization to halve BRAM and DSP usage.

**Q: What is the maximum frequency and how did you calculate it?**
A: F_max = 1 / (T_clk - WNS) = 1 / (10 - 2.109) ns = 1 / 7.891 ns = 126.7 MHz.

**Q: Why BRAM for weight storage?**
A: BRAM provides dedicated synchronous storage with registered read ports (1-cycle latency). Using distributed RAM (LUTs) would consume 25 LUTs per weight bit. BRAM keeps weight access completely off the LUT fabric.
