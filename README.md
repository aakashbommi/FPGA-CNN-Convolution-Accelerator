# FPGA-Based CNN Convolution Accelerator

A pipelined **5×5 CNN convolution accelerator** implemented in Verilog HDL on the **Xilinx Artix-7 XC7A35T (Basys3)** FPGA.  
Designed as part of M.Tech dissertation work at **MNIT Jaipur**.

> **Objective:** Design and implement a high-throughput FPGA-based CNN convolution accelerator using a streaming architecture, pipelined datapath, and 25 parallel DSP-mapped MAC units to maximize convolution throughput while meeting 100 MHz timing on a resource-constrained FPGA.

---

## Features

- Pipelined **5×5 convolution** with streaming pixel input
- **25 parallel MAC operations** explicitly mapped to **DSP48E1 slices** via `use_dsp` synthesis attributes
- **BRAM inferred via `(* ram_style = "block" *)` synthesis attribute** for on-chip kernel-weight storage (not the Block Memory Generator IP wizard — Vivado infers a BRAM36 primitive directly from RTL)
- **25-element sliding-window shift register** for pixel window generation
- **ReLU activation** (combinational, zero latency)
- **2-sample streaming max-pooling**
- **8-bit pixel / weight datapath → 32-bit accumulator** through a multi-stage balanced pipeline adder tree
- **100 MHz timing closure** — WNS = +2.109 ns, zero failing endpoints
- Hardware validated on **Basys3** using DIP switch pixel input and LED output monitoring

---

## Resource Utilization (Artix-7 XC7A35T)

| Resource    | Used | Available | Utilization |
|-------------|------|-----------|-------------|
| LUT         | —    | 20,800    | **1.46%**   |
| FF          | —    | 41,600    | **1.08%**   |
| DSP48E1     | 25   | 90        | **27.8%**   |
| BRAM        | —    | 50        | **1%**      |
| Fmax        | —    | —         | **100 MHz** |

*Numbers from Vivado implementation report (post-route). WNS = +2.109 ns on `xc7a35tcpg236-1`.*

---

## Results

- Successfully implemented and validated on the Digilent Basys3 (Artix-7 XC7A35T) FPGA.
- Achieved **100 MHz timing closure** with **WNS = +2.109 ns** and zero timing violations.
- Implemented a fully pipelined 5×5 convolution datapath using **25 parallel DSP48E1-based MAC units**.
- Verified functionality through RTL simulation and on-board hardware testing using switch-controlled pixel input and LED-based output monitoring.

---

## Architecture

```
pixel_in [7:0]  ──►  input_layer  ──►  sliding_window (25-element shift reg)
                                                  │
                     weight_bram  ──────────────►  │
                  (BRAM, 25×8-bit)                 │
                                                   ▼
                                           conv5x5 (25 × DSP48E1 MACs)
                                          + multi-stage pipeline adder tree
                                                   │
                                                   ▼
                                               relu (combinational)
                                                   │
                                                   ▼
                                           max_pool (2-sample)
                                                   │
                                               out [31:0]  ──►  LEDs
```

### Pipeline Data Flow

1. **`input_layer.v`** — Validates streaming pixel input; asserts `conv_valid`
2. **`weight_bram.v`** — Stores 25 kernel weights in BRAM; loads into registers at startup; asserts `weights_ready`
3. **`sliding_window_bram_row.v`** — 25-element shift register; outputs current 5×5 pixel window (`w0..w24`) every clock
4. **`conv5x5.v`** — 25 parallel `pixel × weight` multiplications on DSP48E1 slices; multi-stage pipeline adder tree accumulates to 32-bit result
5. **`relu.v`** — Combinational ReLU: `out = (in > 0) ? in : 0`
6. **`max_pool.v`** — Streaming 2-sample max pool; outputs `max(sample_1, sample_2)` every 2 valid inputs

---

## Repository Structure

```
fpga-cnn-accelerator/
├── rtl/                        # Synthesizable Verilog source files
│   ├── cnn_top.v               # Top-level module
│   ├── conv5x5.v               # 5×5 convolution with DSP48E1 mapping
│   ├── weight_bram.v           # BRAM-inferred kernel weight storage
│   ├── sliding_window_bram_row.v  # 25-element pixel window shift register
│   ├── relu.v                  # ReLU activation (combinational)
│   ├── max_pool.v              # 2-sample streaming max-pooling
│   ├── input_layer.v           # Input validity control
│   ├── input_router.v          # Input routing logic
│   ├── controller.v            # Datapath control FSM
│   ├── load_bram.v             # BRAM initialization helper
│   └── basys3_top.v            # Basys3 board top-level wrapper
├── sim/
│   └── tb_cnn.v                # RTL testbench
├── constraints/
│   └── Basys-3-Master.xdc      # Xilinx timing and pin constraints (100 MHz)
├── images/                     # Waveform screenshots, timing reports
└── docs/
    ├── FPGA_CNN_INTERVIEW_PREP.md    # Architecture deep-dive + Q&A
    ├── PROJECT_EXPLANATION.md        # Detailed technical explanation
    └── PROJECT_EXPLANATION_SIMPLE.md # Beginner-friendly walkthrough
```

---

## Key Design Decisions

| Decision | Implementation | Reason |
|----------|---------------|--------|
| BRAM for weights | `(* ram_style = "block" *)` attribute | Frees LUT fabric; dedicated memory primitive |
| DSP48E1 for MACs | `(* use_dsp = "yes" *)` attribute × 25 | Faster than LUT multipliers; no fabric area cost |
| Parallel MACs | All 25 multiplications in 1 clock | Maximum throughput; no multi-cycle control |
| Pipeline adder tree | Registers between adder stages | Breaks long combinational paths → meets 100 MHz |
| Streaming input | 1 pixel per clock | Matches natural image row-scan order |

---

## How to Simulate

Open in **Xilinx Vivado**:

1. Create a new project targeting `xc7a35tcpg236-1` (Basys3)
2. Add all files from `rtl/` as design sources
3. Add `sim/tb_cnn.v` as a simulation source
4. Add `constraints/Basys-3-Master.xdc` as a constraint file
5. Run **Behavioral Simulation** → observe `out[31:0]` and `valid_out`

---

## How to Synthesize & Implement

```
1. Open Vivado → Create Project → RTL Project
2. Add Sources: rtl/*.v
3. Add Constraints: constraints/Basys-3-Master.xdc
4. Set Top Module: basys3_top
5. Run Synthesis → Run Implementation → Generate Bitstream
6. Program Device (Basys3 connected via USB-JTAG)
```

**Hardware Test:**  
- Use **SW[7:0]** (DIP switches) to input 8-bit pixel values  
- Observe convolution result on **LED[15:0]** (lower 16 bits of 32-bit output)

---

## Tools & Target

| Item | Detail |
|------|--------|
| HDL | Verilog HDL |
| Tool | Xilinx Vivado 2020+ |
| Target FPGA | Artix-7 XC7A35T-1CPG236 |
| Board | Digilent Basys3 |
| Clock | 100 MHz (W5 pin) |
| I/O | SW[7:0] → pixel_in, LED[15:0] → out[15:0] |

---

## Future Work

- Support configurable kernel sizes (3×3 and 7×7)
- Add AXI4-Stream interface for high-speed image input
- Extend to multi-channel RGB image processing
- Parameterize image dimensions and feature-map sizes
- Integrate multiple convolution layers for complete CNN inference

---

## Author

**Aakash Bommireddy**  
M.Tech — Embedded Systems, MNIT Jaipur (2024–2026)  
[aakashbommi212@gmail.com](mailto:aakashbommi212@gmail.com) | [LinkedIn](https://linkedin.com/in/aakash-bommi-75647a213)
