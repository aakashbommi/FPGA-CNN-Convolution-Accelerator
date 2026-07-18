# PPT CONTENT — FPGA-Based CNN Convolution Accelerator
### College Presentation | Copy slide content directly into PowerPoint

> **Slide count:** 16 slides | **Target time:** 15–20 minutes
> **Format tip:** Each slide section = one PPT slide. Use bullet points as-is.

---

---

## SLIDE 1 — TITLE SLIDE

**Title:**
FPGA-Based Hardware Accelerator for CNN Convolution Layer

**Subtitle:**
Design and Implementation on Xilinx Artix-7 (Basys3 Board)

**Your details:**
- Name: Aakash Bommireddy
- Program: M.Tech — Embedded Systems
- Department of Electronics and Communication Engineering
- Malaviya National Institute of Technology, Jaipur
- Guide: Prof. [Name]

---

---

## SLIDE 2 — OUTLINE

**Title:** Agenda

1. Introduction & Motivation
2. Problem Statement
3. What is CNN Convolution?
4. Proposed Architecture
5. Key Hardware Modules
6. Pipelined Adder Tree
7. Implementation Results
8. Timing & Resource Analysis
9. Conclusion & Future Scope

---

---

## SLIDE 3 — INTRODUCTION

**Title:** Introduction

**The Growing Need for Edge AI:**
- CNNs power modern image recognition, autonomous driving, and smart cameras
- The Convolution Layer = **90% of total CNN computation**
- Running CNNs on CPUs is too slow for real-time use — CPUs process ONE multiplication at a time

**Why FPGA?**

| Platform | Parallelism | Power | Latency |
|----------|-------------|-------|---------|
| CPU | Low (serial) | ~65W | Variable |
| GPU | High | ~200W | Batch |
| **FPGA** | **Custom** | **~5W** | **Deterministic** |

**Key Insight:**
> "FPGAs give GPU-level parallelism at embedded-level power — ideal for edge AI."

**This Project:**
Implements a fully pipelined 5×5 convolution engine on a Basys3 FPGA at 100 MHz+

---

---

## SLIDE 4 — PROBLEM STATEMENT

**Title:** Problem Statement

**Statement:**
> "To design and implement an area-efficient, pipelined hardware accelerator for 5×5 CNN convolution on Xilinx FPGA, achieving maximum throughput with minimal resource utilization."

**Objectives:**
- Design a pipelined 5×5 convolution engine using dedicated DSP48 multiplier blocks
- Implement a streaming sliding-window for continuous pixel processing
- Integrate ReLU activation and max-pooling in hardware
- Achieve timing closure at > 100 MHz operating frequency
- Minimize LUT / Flip-Flop usage for scalability

**Target Platform:** Basys3 — Xilinx Artix-7 XC7A35T FPGA

---

---

## SLIDE 5 — WHAT IS CNN CONVOLUTION?

**Title:** Understanding Convolution (The Core Operation)

**What is a Kernel / Filter?**
- A 5×5 grid of 25 numbers (called "weights")
- It slides across the image — like a stamp
- At each position: **multiply each kernel value with the overlapping pixel, then add all 25 results**
- This produces ONE output pixel (called a feature map value)

**Math:**
$$Y(i,j) = \sum_{m=0}^{4} \sum_{n=0}^{4} X(i+m,\; j+n) \times W(m,n)$$

**In Numbers:**
- Input image: 32×32 = 1024 pixels (8-bit grayscale)
- Kernel: 5×5 = 25 weights
- Output feature map: 28×28 = 784 output pixels
- Operations per output pixel: **25 multiplications + 24 additions**

**The Problem:**
- 784 output pixels × 25 mults = **19,600 multiplications** per frame
- CPU does this serially → your FPGA does **all 25 multiplications in ONE clock cycle**

---

---

## SLIDE 6 — TOP-LEVEL ARCHITECTURE

**Title:** Proposed System Architecture

**Block Diagram (draw this):**

```
                    ┌─────────────────────────────────────────┐
                    │           BASYS3 FPGA BOARD              │
                    │                                         │
 SW[7:0] ──────────►│  ┌──────────┐   ┌──────────────────┐   │
 Button  ──────────►│  │  Input   │──►│   CNN CORE       │──►│  LED[15:0]
 100MHz CLK ───────►│  │  Layer   │   │                  │   │
                    │  └──────────┘   │ Sliding Window   │   │
                    │                 │      ↓           │   │
                    │  ┌──────────┐   │ 25 DSP Multipliers│   │
                    │  │ Weight   │──►│      ↓           │   │
                    │  │  BRAM    │   │ Pipelined Adder  │   │
                    │  └──────────┘   │      ↓           │   │
                    │                 │    ReLU           │   │
                    │  ┌──────────┐   │      ↓           │   │
                    │  │   FSM    │──►│  Max Pooling     │   │
                    │  │Controller│   │      ↓           │   │
                    │  └──────────┘   │  Feature Map Out │   │
                    │                 └──────────────────┘   │
                    └─────────────────────────────────────────┘
```

**Data Flow:**
`Input Pixels → Sliding Window → 25 Parallel Multipliers → Adder Tree → ReLU → Max Pool → Output`

---

---

## SLIDE 7 — KEY MODULES OVERVIEW

**Title:** Design Modules at a Glance

| Module | File | What It Does |
|--------|------|--------------|
| **Basys3 Top** | `basys3_top.v` | Maps board I/O (switches, LEDs, clock) to the CNN core |
| **CNN Top** | `cnn_top.v` | Wires all sub-modules together |
| **Input Layer** | `input_layer.v` | Accepts pixel stream, drives 2 parallel conv engines |
| **Sliding Window** | `sliding_window_bram_row.v` | Generates a new 5×5 window every clock cycle |
| **Weight BRAM** | `weight_bram.v` | Stores 25 kernel weights in on-chip Block RAM |
| **Conv 5×5** | `conv5x5.v` | 25 parallel DSP multipliers + 5-stage adder tree |
| **ReLU** | `relu.v` | Clips negative values to zero (combinational) |
| **Max Pool** | `max_pool.v` | Picks max of every 2 consecutive output values |
| **Controller** | `controller.v` | FSM that sequences all processing stages |

---

---

## SLIDE 8 — SLIDING WINDOW GENERATOR

**Title:** Streaming Sliding Window Generator

**The Problem It Solves:**
- Convolution needs a 5×5 patch of pixels at every position
- Reading 25 pixels from memory every cycle is expensive
- Solution: Use a **shift-register** — shift one pixel, get a new window "for free"

**How It Works:**
```
New pixel enters here
        ↓
[p0][p1][p2][p3][p4]    ← Row 0 of 5×5 window
[p5][p6][p7][p8][p9]    ← Row 1
[p10]...............[p14] ← Row 2
[p15]...............[p19] ← Row 3
[p20]...............[p24] ← Row 4

Every clock: everything shifts right, new pixel enters at p0
All 25 outputs available simultaneously for convolution
```

**Key Property:**
- After initial 25-cycle fill: **one new valid window per clock cycle**
- Only **200 Flip-Flops** needed (25 × 8-bit registers)
- Zero BRAM needed for the window itself

---

---

## SLIDE 9 — CONVOLUTION ENGINE (CORE MODULE)

**Title:** Pipelined 5×5 Convolution Engine — The Heart of the Design

**Inputs:** 25 pixel values (w0–w24) + 25 weight values (k0–k24)
**Output:** 32-bit accumulated convolution result

**Stage 0 — 25 Parallel Multiplications:**
- `m0 = w0×k0, m1 = w1×k1, ..., m24 = w24×k24`
- All 25 happen **simultaneously** using DSP48 hardware blocks
- Synthesis attribute `(* use_dsp = "yes" *)` forces DSP mapping

**Why DSP48 blocks instead of LUTs?**
- Hardened multiplier blocks built into the FPGA fabric
- Each 8×8 multiplication uses 1 DSP48 instead of ~60 LUTs
- **Saves: 25 × 60 = 1,500 LUTs** — all free for other logic
- Faster: DSP48s have shorter internal paths → higher Fmax

---

---

## SLIDE 10 — 5-STAGE PIPELINED ADDER TREE

**Title:** 5-Stage Balanced Adder Tree

**The Challenge:** Sum 25 products into 1 result without creating a long combinational chain

**Why Not a Single Chain?** Adding 25 numbers in series = 24 additions in a row = critical path too long → low Fmax

**Solution: Binary Tree of Adders**

```
Level 0: m0  m1  m2  m3  m4  m5  m6 ... m22 m23  m24
              \  /    \  /    \  /    \  /    \  /    |
Level 1:      s0      s1      s2  ...  s10   s11     |
                \    /          \    /                |
Level 2:        t0               t1   ...  t5        |
                  \            /               \     /
Level 3:           u0                      u1   u2+m24
                     \                   /
Level 4:              v0             v1
                        \           /
Level 5:                  RESULT ✓
```

**Each level = 1 pipeline register = 1 clock cycle**

| Pipeline Stage | Operation | Output |
|---------------|-----------|--------|
| Stage 1 | 12 pair sums | 12 values |
| Stage 2 | 6 sums | 6 values |
| Stage 3 | 3 sums | 3 values |
| Stage 4 | 2 sums | 2 values |
| Stage 5 | Final sum | 1 result ✓ |

**Total latency: 5 clock cycles | Throughput: 1 output per clock (after fill)**

---

---

## SLIDE 11 — ReLU & MAX POOLING

**Title:** ReLU Activation + Max Pooling in Hardware

**ReLU (Rectified Linear Unit):**

$$\text{ReLU}(x) = \max(0,\; x)$$

- If x > 0 → output x unchanged
- If x ≤ 0 → output 0

Hardware: Just check the sign bit → output a MUX
- **Zero additional clock cycles** (purely combinational)
- **Zero LUT cost** (one 32-bit comparator + MUX)
- Why it matters: removes negative values, introduces non-linearity needed for learning

---

**Max Pooling:**
- Takes every 2 consecutive feature map values, outputs the larger one
- Reduces output size by 2× (downsampling)

Implementation (toggle-based, streaming):
```
Toggle=0: buffer ← current pixel (hold)
Toggle=1: output ← MAX(current pixel, buffer)
```
- **2 clock cycles per output**
- Only 1 comparator + 1 register needed

---

---

## SLIDE 12 — PIPELINE TIMING DIAGRAM

**Title:** Pipeline in Action — 1 Output Every Clock

```
Cycle:       1    2    3    4    5    6    7    8    9   10 ...
             ─────────────────────────────────────────────────
Sliding Win: [P0] [P1] [P2] [P3] [P4] [P5] [P6] [P7] [P8]
25 × Mult:        [P0] [P1] [P2] [P3] [P4] [P5] [P6] [P7]
Adder St.1:            [P0] [P1] [P2] [P3] [P4] [P5] [P6]
Adder St.2:                 [P0] [P1] [P2] [P3] [P4] [P5]
Adder St.3:                      [P0] [P1] [P2] [P3] [P4]
Adder St.4:                           [P0] [P1] [P2] [P3]
Adder St.5:                                [P0] [P1] [P2]
ReLU:                                           [P0] [P1]
Max Pool:                                            [P0]✓
```

**Total latency (first output): ~31 cycles** (25 window fill + 5 pipeline + 1 pool)
**After that: 1 NEW OUTPUT EVERY SINGLE CLOCK CYCLE**

This is the power of pipelining — like an assembly line. Every station is always busy.

---

---

## SLIDE 13 — IMPLEMENTATION RESULTS

**Title:** Synthesis & Implementation Results (Xilinx Vivado)

**Target Device:** Xilinx Artix-7 XC7A35T (Basys3 Board)

### Timing Results:

| Metric | Value | Status |
|--------|-------|--------|
| Maximum Frequency (Fmax) | **132.7 MHz** | ✓ |
| Worst Negative Slack (WNS) | **+2.466 ns** | PASS ✓ |
| Worst Hold Slack (WHS) | **+0.116 ns** | PASS ✓ |
| Failing Timing Endpoints | **0 / 1965** | PASS ✓ |

### Resource Utilization:

| Resource | Used | Available | Utilization |
|----------|------|-----------|-------------|
| LUT | ~760 | 20,800 | **2.19%** |
| Flip-Flops | ~660 | 41,600 | **1.58%** |
| DSP48 Slices | **25** | 90 | 27.8% |
| Block RAM | [from report] | 50 | — |

### Performance:
> **25 MACs × 132.7 MHz ≈ 3.3 GMAC/s ≈ 6.5 GOP/s**

---

---

## SLIDE 14 — WHY THESE RESULTS MATTER

**Title:** Design Decisions That Made This Possible

| Decision | Why | Benefit |
|----------|-----|---------|
| DSP48 for all multipliers | Hardened blocks, no LUT usage | Saved ~1,500 LUTs |
| 5-stage pipeline | Limits each stage to ONE addition | Fmax = 132.7 MHz |
| 8-bit pixel, 32-bit accumulator | 25 × 255 × 255 = 1.6M → fits in 32 bits | No overflow |
| BRAM for kernel weights | Zero-cycle latency, scalable to multi-filter | Saves fabric FF |
| Streaming architecture | No full feature-map buffer needed | Saves BRAM |

**LUT Savings from DSP Mapping:**
- Without DSP: each 8×8 multiplier uses ~60 LUTs
- 25 multipliers × 60 LUTs = **1,500 LUTs avoided**
- That's why overall LUT utilization is only **2.19%**

**Low utilization = Scalable:**
Remaining 97.8% of fabric can fit ~40 more convolution engines → path to full CNN

---

---

## SLIDE 15 — CONCLUSION

**Title:** Conclusion

**What Was Achieved:**
- Designed and implemented a fully pipelined 5×5 CNN convolution accelerator on Xilinx Artix-7 FPGA
- Achieved **132.7 MHz** operating frequency with complete timing closure (zero violations)
- Throughput: **1 convolution output per clock cycle** after pipeline fills
- Resource usage: only **2.19% LUT, 1.58% FF** — extremely area-efficient
- Performance: **~6.5 GOP/s** using just 25 DSP48 slices

**Key Takeaways:**
- FPGA delivers true spatial parallelism — 25 multiplications in 1 clock cycle
- Pipelining trades latency for throughput — after 31-cycle startup, output rate is 1/cycle
- Extremely low utilization proves this is a scalable building block for larger CNNs

---

**Future Scope:**
- Multi-filter: instantiate N engines → N feature maps simultaneously
- Deeper networks: add fully-connected layer, multi-layer chaining
- AXI-Stream interface: integrate into Zynq SoC for PS-PL communication
- INT8 quantization-aware training for real MNIST/CIFAR accuracy validation
- Clock gating for power optimization on idle DSP slices

---

---

## SLIDE 16 — THANK YOU

**Title:** Thank You

Questions?

---
Aakash Bommireddy
M.Tech — Embedded Systems | MNIT Jaipur

---

---

# SPEAKER NOTES (What to Say for Each Slide)

**Slide 3 (Introduction):**
> "The core motivation is simple — CNNs are everywhere, but running them on a CPU is like doing 20,000 multiplications one by one. An FPGA can do all 25 multiplications for one output pixel simultaneously, in a single clock cycle. That's the fundamental advantage."

**Slide 5 (Convolution):**
> "If the panel asks you to explain convolution — just say: take a 5×5 patch of pixels, multiply each with the corresponding kernel weight, add all 25 products. That's one output pixel. We slide this window across the whole image."

**Slide 9 (Conv Engine):**
> "The most important slide. The key hardware decision was using DSP48 blocks — these are dedicated multiplier units hardened into the FPGA silicon. Using them instead of LUTs saved 1,500 LUTs and made the critical path shorter."

**Slide 10 (Adder Tree):**
> "Why 5 stages? Because ceil(log₂(25)) = 5. You need 5 levels in a binary tree to reduce 25 numbers down to 1. If I had used a linear chain of 24 adders, the Fmax would drop from 132 MHz to about 40 MHz."

**Slide 13 (Results):**
> "The most important number is WNS = +2.466 ns. Positive means timing is closed — the chip would work correctly if fabricated. Zero failing endpoints out of 1965 means every single timing path in the design is met."

---

# EXPECTED PANEL QUESTIONS & ANSWERS

**Q: Why 5 pipeline stages? Why not 3 or 10?**
A: Minimum depth for a balanced binary tree of 25 inputs is ceil(log₂(25)) = 5. More stages = unnecessary latency. Fewer stages = unbalanced tree, longer critical path, lower Fmax.

**Q: What happens if you remove pipelining?**
A: The adder tree becomes 24 additions deep in one combinational path. Fmax drops from 132 MHz to roughly 40 MHz.

**Q: Why DSP48 instead of LUTs for multiplication?**
A: DSP48 blocks are dedicated hardened multipliers — faster and use zero LUTs. Each 8×8 multiplication in LUTs needs ~60 LUTs and creates a long carry chain. 25 LUT multipliers would use 1,500 LUTs and limit Fmax.

**Q: What is WNS and why does it matter?**
A: Worst Negative Slack. If WNS is positive, all timing paths meet the clock period constraint — the design will work at the target frequency. WNS = +2.466 ns means we have 2.466 ns of margin.

**Q: Can this handle 3×3 convolution?**
A: Yes — set 16 of the 25 weights to zero. The 16 corresponding multipliers produce 0 and don't affect the sum.

**Q: What is the difference between latency and throughput here?**
A: Latency is 31 cycles (time for the FIRST output). Throughput is 1 output per cycle (rate after pipeline fills). Like a factory assembly line — it takes time to fill, but once full, one product exits every cycle.

**Q: Why 32-bit accumulator instead of 16-bit?**
A: Maximum possible value = 25 × 255 × 255 = 1,625,625. This needs at least 21 bits. 32-bit gives safe headroom for multiple channels or biases.

**Q: How would you scale this to run VGG-16?**
A: Instantiate multiple conv engines (resources allow ~40 on this FPGA). Add AXI-DMA for weight loading from DDR, FIFO buffers between layers, and a host controller via Zynq PS.
