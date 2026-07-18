# FPGA-Based CNN Convolution Accelerator — Interview Preparation

---

## 1. One-Line Project Summary
> Built a pipelined 5×5 CNN convolution accelerator on Artix-7 FPGA using Verilog HDL, with Xilinx BRAM IP for kernel storage, 25 DSP48E1 slices for parallel MAC operations, and 100 MHz timing closure.

---

## 2. Architecture Overview

```
                          ┌──────────────────────────────────────────────────┐
  pixel_in [7:0]          │               cnn_top.v                          │
  (8-bit, streaming) ───► │                                                   │
                          │  ┌─────────────┐     ┌──────────────────────┐    │
                          │  │ input_layer │     │  weight_bram         │    │
                          │  │ (validity   │     │  (* ram_style=block *)│    │
                          │  │  control)   │     │  25 × 8-bit weights  │    │
                          │  └──────┬──────┘     └──────────┬───────────┘    │
                          │         │ conv_valid             │ weight_data    │
                          │         └──────────────┬─────────┘               │
                          │                        │ enable_pipeline          │
                          │                        ▼                         │
                          │  ┌─────────────────────────────┐                 │
                          │  │   sliding_window_bram_row   │                 │
                          │  │   25-element shift register  │                 │
                          │  │   w0..w24 (pixel window)     │                 │
                          │  └──────────────┬──────────────┘                 │
                          │                 │ w0..w24                        │
                          │                 ▼                                │
                          │  ┌─────────────────────────────┐                 │
                          │  │          conv5x5             │                 │
                          │  │  25 × (* use_dsp="yes" *)    │                 │
                          │  │  multiplications (DSP48E1)   │                 │
                          │  │  + multi-stage pipeline      │                 │
                          │  │    adder tree → 32-bit result│                 │
                          │  └──────────────┬──────────────┘                 │
                          │                 │ conv_out [31:0]                │
                          │                 ▼                                │
                          │  ┌──────────────────┐                            │
                          │  │      relu         │  max(0, x) — combinational│
                          │  └────────┬─────────┘                            │
                          │           │                                      │
                          │           ▼                                      │
                          │  ┌──────────────────┐                            │
                          │  │    max_pool       │  2-sample streaming max   │
                          │  └────────┬─────────┘                            │
                          │           │ out [31:0], valid_out                │
                          └───────────┼──────────────────────────────────────┘
                                      │
                                    LEDs (output monitoring on Basys3)
```

---

## 3. Module-by-Module Explanation

### `weight_bram.v` — Kernel Weight Storage (BRAM IP)
- Stores **25 kernel weights** (8-bit each) for the 5×5 filter
- Uses `(* ram_style = "block" *)` Vivado synthesis attribute → Vivado maps this to a **BRAM36/BRAM18 primitive** instead of LUT-based distributed RAM
- Sequential read: on each clock with `en=1`, outputs `data` with one cycle latency
- `cnn_top` loads all 25 weights into a local register array at startup before enabling the pipeline (`weights_ready` handshake)

**Why BRAM?** Using distributed LUT-RAM for this would consume ~25 LUTs. BRAM is a dedicated resource that frees up LUTs for routing logic and is more power-efficient for read-only lookup tables.

### `sliding_window_bram_row.v` — Sliding Window Buffer
- A **25-element shift register** that continuously shifts in new pixels
- Outputs all 25 elements (`w0..w24`) in parallel every clock cycle
- When a new pixel comes in, the oldest pixel falls off the end — this is the "sliding" motion across the image
- Synthesizes to flip-flops (could infer SRL or BRAM depending on depth, but without `ram_style` attribute, Vivado uses FFs/SRLs here)

**Analogy:** Imagine a 25-slot conveyor belt. Each clock, one new pixel enters from the left and all others shift right. The 25 slots represent the current 5×5 window.

### `conv5x5.v` — 5×5 Convolution (DSP48E1 Slices)
- Performs **25 parallel multiplications** (pixel × weight), each with `(* use_dsp = "yes" *)` attribute
- Vivado maps each multiplication to a **DSP48E1 slice** (dedicated hardware multiplier on Artix-7)
- Results summed via a **multi-stage balanced pipeline adder tree**:
  - Stage 1: 25 products → 12 partial sums (adjacent pairs added)
  - Stage 2: 12 sums → 6 sums
  - Stage 3+: Continues until 1 final 32-bit accumulator result
- Pipeline registers between stages prevent long combinational paths → achieves 100 MHz

**Why 25 parallel multipliers?** Doing them sequentially (one multiplier, 25 cycles) would require more complex control logic and 25× latency. Parallel MAC gives maximum throughput at the cost of more hardware (DSP slices).

### `relu.v` — ReLU Activation
- Purely combinational: `out = (in > 0) ? in : 0`
- Implements the standard CNN ReLU non-linearity
- No clock needed — adds zero pipeline latency

### `max_pool.v` — 2-Sample Max Pooling
- Streaming 2-sample max pool: buffers first value, on second value outputs `max(first, second)`
- Reduces output dimensionality by 2× (standard downsampling in CNNs)
- Toggle flip-flop tracks odd/even sample pairs

---

## 4. Key Design Decisions (Why These Choices?)

| Decision | What Was Done | Why |
|----------|--------------|-----|
| **BRAM for weights** | `(* ram_style = "block" *)` | Frees LUTs, uses dedicated memory resource, lower power |
| **DSP48E1 for MAC** | `(* use_dsp = "yes" *)` | 18×18 signed multiplier in DSP is faster & doesn't use LUT fabric |
| **Parallel MAC (25 multipliers)** | All 25 multiplications in one clock | Maximum throughput, no multi-cycle control complexity |
| **Pipeline adder tree** | Registers between adder stages | Breaks long combinational path → meets 100 MHz timing |
| **Streaming input** | 8-bit pixel per clock | Matches natural image row-scan order |
| **Handshake (`weights_ready`, `conv_valid`)** | Gate pipeline enable | Ensures correct data flow: weights loaded before processing starts |

---

## 5. Implementation Results

| Parameter | Value |
|-----------|-------|
| Target Device | Xilinx Artix-7 XC7A35T (Basys3) |
| Clock Frequency | 100 MHz |
| WNS (Worst Negative Slack) | +2.109 ns (timing MET) |
| LUT Utilization | 1.46% |
| FF (Flip-Flop) Utilization | 1.08% |
| DSP48E1 Utilization | 27.8% (25 DSP slices used) |
| BRAM Utilization | 1% |
| Input | 8-bit pixel via Basys3 switches (sw[7:0]) |
| Output | 32-bit convolution result via LEDs |

---

## 6. Common Interview Questions & Answers

---

**Q1: What is convolution in the context of a CNN?**

> Convolution slides a small filter (kernel) over an input image. At each position, it multiplies the overlapping pixel values by the kernel weights and sums all products into a single output value. For a 5×5 kernel over a 32×32 image, this produces a 28×28 output feature map. The sum I compute is: `result = Σ(pixel[i] × weight[i])` for i = 0 to 24.

---

**Q2: Why did you use BRAM instead of registers for kernel weights?**

> BRAM is a dedicated memory primitive on the FPGA that doesn't consume routing LUTs. For storing 25 weights that are read-only after initialization, BRAM is more resource-efficient. I used the `ram_style = "block"` synthesis attribute to direct Vivado to infer a BRAM primitive instead of distributed LUT-RAM. This freed up LUTs for the pipeline logic and reduced routing congestion.

---

**Q3: Why use 25 DSP48E1 slices instead of a shared multiplier?**

> A shared multiplier would require 25 clock cycles per convolution output (one multiply per cycle), adding latency and control complexity. Using 25 parallel DSP48E1 slices allows all 25 pixel×weight multiplications to complete in one clock cycle. The DSP48E1 has an 18×18 signed multiplier built into it — it's faster, uses no LUT fabric, and is the architecturally correct resource for MAC operations on Artix-7.

---

**Q4: How does the sliding window work?**

> It's a 25-element shift register. Every clock cycle, one new pixel shifts in from the left and the oldest pixel falls off the right. At any point in time, all 25 elements represent the current 5×5 neighborhood being processed. This eliminates the need for a line buffer or FIFO and directly feeds the 25 inputs of the conv5x5 module.

---

**Q5: What is a pipeline adder tree and why did you use one?**

> A pipeline adder tree is a multi-stage binary tree of adders with registers between stages. For 25 multiplications, adding them all in one combinational chain would create a path of ~25 additions = extremely long delay = cannot meet timing. Instead, I split the additions into stages:  
> - Stage 1: Add adjacent pairs → 12 partial sums  
> - Stage 2: Add pairs again → 6 sums  
> - ...until 1 final result  
> Each stage is one clock cycle. The depth is log2(25) ≈ 5 stages. This is how we achieve 100 MHz — no single combinational path is longer than one adder.

---

**Q6: How did you verify the design?**

> Two levels of verification:  
> 1. **RTL Simulation (Vivado Simulator):** Applied known pixel values as test vectors and checked the convolution output matches manually calculated expected results.  
> 2. **Hardware Validation (Basys3 FPGA):** Used the 8 on-board DIP switches as the 8-bit pixel input. Observed the 32-bit convolution result on the LEDs. Applied specific pixel patterns and verified the output LED pattern matched simulation.

---

**Q7: What is WNS and what does +2.109 ns mean?**

> WNS = Worst Negative Slack. In timing analysis, slack is the margin between the actual data arrival time and the required time (clock period minus setup time). A positive WNS means timing is MET — the slowest path finishes 2.109 ns BEFORE the clock edge requires it. Negative WNS = timing violation = the design cannot run at that frequency. My +2.109 ns means the design runs comfortably at 100 MHz.

---

**Q8: What is ReLU and why is it combinational?**

> ReLU (Rectified Linear Unit) is a non-linear activation function: `f(x) = max(0, x)`. In hardware it's just a comparator: if the convolution result is positive, pass it through; if negative or zero, output zero. There's no state involved — it's purely a combinational `if` statement — so it adds zero clock cycles of latency to the pipeline.

---

**Q9: What does 27.8% DSP utilization mean? Is that a concern?**

> The Artix-7 XC7A35T has 90 DSP48E1 slices. I used 25 of them (25/90 = 27.8%). This is reasonable — the design uses roughly a quarter of the DSP resources, leaving significant headroom for additional CNN layers or other functions. If scaling to multiple convolutional layers, I would need to consider DSP sharing or a different architecture to stay within the 90-slice budget.

---

**Q10: What would you do differently if you had to scale this to a larger CNN?**

> A few architectural improvements:  
> 1. **Parameter-driven modules** — make kernel size, data width, and image size configurable via Verilog parameters instead of fixed 5×5.  
> 2. **Systolic array architecture** — for larger kernels or multiple layers, a systolic array reuses the same MAC units across time (time-multiplexed), trading throughput for resource efficiency.  
> 3. **AXI interface** — replace the switch-based input with an AXI-Stream interface so the accelerator can receive data from a processor over a standard bus.  
> 4. **Full line buffer BRAM** — for larger images, the sliding window needs a proper 5-row BRAM line buffer (not just a 25-element shift register) to correctly handle row boundaries.  
> 5. **Double-buffering weights** — for runtime kernel updates, use two BRAMs and ping-pong between them.
