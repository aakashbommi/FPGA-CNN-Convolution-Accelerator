# Your Project Explained From ZERO — Assume I Know Nothing

> Read this top to bottom. Every term is explained the first time it appears. No prior knowledge needed. Take your time.

---

# PART 1: THE ABSOLUTE BASICS (What Even Is This?)

## 1.1 What is a picture, to a computer?

A computer cannot "see" a picture like you do. To a computer, a black-and-white picture is just a **grid of numbers**.

Imagine a tiny 5×5 photo. The computer stores it like this:

```
 12   45   78  200  101
 33   90  150  255   10
  5   60  120  180   90
 70   80   25   40  130
100  110  120  130  140
```

- Each number is one **pixel** (one tiny dot of the image).
- The number tells you **how bright** that dot is.
- **0 = pure black**, **255 = pure white**, numbers in between = shades of gray.
- Why 255 as the max? Because each pixel is stored in **8 bits** (8 binary digits), and 8 bits can count from 0 to 255. That's it. (This is what "8-bit grayscale" means.)

**Your project uses a 32×32 image** = a grid of 32 rows × 32 columns = 1024 pixels, each a number from 0 to 255.

---

## 1.2 What is a CNN? (Convolutional Neural Network)

A **Neural Network** is a computer program that learns to recognize things — like telling apart a cat from a dog in a photo.

A **Convolutional** Neural Network (CNN) is a special type built for **images**. It's the technology behind:
- Face unlock on your phone
- Self-driving cars seeing pedestrians
- Apps that identify a plant from a photo

A CNN looks at an image in **layers**, step by step:
1. First layer finds simple things: **edges, lines, corners**.
2. Next layer combines edges into **shapes**.
3. Next layer combines shapes into **objects** (an eye, a wheel, a nose).
4. Final layer decides: "This is a cat."

**The single most important operation inside a CNN is called CONVOLUTION.** That's what your project builds in hardware. Let's understand it.

---

## 1.3 What is Convolution? (The Heart of Everything)

Convolution sounds scary but the idea is simple: **slide a small stamp across the image and at each spot, do some multiplication and addition.**

### The "stamp" is called a KERNEL (or filter)

A kernel is a small grid of numbers — in your project it's **5×5** (25 numbers). Think of it as a little magnifying lens that detects a specific pattern (like a vertical edge).

Example kernel (5×5 = 25 weights):
```
 1   1   1   1   1
 1   1   1   1   1
 1   1   1   1   1
 1   1   1   1   1
 1   1   1   1   1
```
(In your project, all 25 kernel numbers are set to **1** for simplicity. These numbers are called **weights**.)

### How convolution works — step by step

**Step 1:** Place the 5×5 kernel on the top-left corner of the image. It covers 25 pixels.

```
IMAGE (showing just top-left 5×5 region under the kernel):
┌────────────────────┐
│ 12  45  78 200 101 │ ← kernel covers these 25 pixels
│ 33  90 150 255  10 │
│  5  60 120 180  90 │
│ 70  80  25  40 130 │
│100 110 120 130 140 │
└────────────────────┘
```

**Step 2:** Multiply each image pixel by the kernel number sitting on top of it:
```
12×1,  45×1,  78×1,  200×1, 101×1,
33×1,  90×1,  150×1, 255×1, 10×1,
... and so on for all 25 pairs
```

**Step 3:** Add up all 25 results into ONE number:
```
12 + 45 + 78 + 200 + 101 + 33 + 90 + ... = (one big number, say 2480)
```

That single number (2480) is **one output pixel**. It summarizes what the kernel "saw" in that 5×5 region.

**Step 4:** Slide the kernel **one pixel to the right** and repeat. Then again. And again. Across the whole image.

```
Position 1:        Position 2:        Position 3:
[X X X X X]. .     .[X X X X X].     . .[X X X X X]
[X X X X X]. .  →  .[X X X X X].  →  . .[X X X X X]
[X X X X X]. .     .[X X X X X].     . .[X X X X X]
 (slides right one step at a time)
```

After sliding across the entire 32×32 image, you get a new, smaller grid of output numbers. **That new grid is the result of convolution.**

### How many output pixels?
- Image is 32×32.
- Kernel is 5×5.
- The kernel can't go off the edge, so it fits in **28 positions across** and **28 positions down**.
- Output = 28×28 = **784 output pixels**.

### The KEY problem your project solves
For **each** of those 784 output pixels, the computer must do:
- **25 multiplications** (one per kernel number)
- **24 additions** (to sum the 25 results)
- = **49 math operations per output pixel**
- × 784 output pixels = **38,416 math operations** for ONE image!

A normal computer (CPU) does these **one at a time**, slowly. Your project makes special hardware that does the **25 multiplications all at once**, super fast. That's the whole point.

---

## 1.4 What is an FPGA? (The Chip You Used)

**CPU (normal computer brain):** Does one instruction at a time, very flexible. Like one very fast worker doing tasks in a list, one by one.

**GPU (graphics card):** Has thousands of small workers, very fast, but uses LOTS of electricity (50–300 watts) and is expensive.

**FPGA (what you used):** A chip where **you design your OWN custom circuit**. 

The magic of an FPGA: it's a "blank slate" of electronic building blocks that you wire together however you want. Instead of writing software that runs on someone else's chip, **you become the chip designer**. You build the exact circuit your problem needs.

FPGA = **Field Programmable Gate Array**:
- **Field Programmable** = you can reprogram it anytime (unlike a permanent chip)
- **Gate Array** = it's a big array of logic gates (tiny electronic switches) you connect together

**Your specific FPGA:** Xilinx Artix-7 XC7A35T, mounted on a student board called the **Basys3** (costs about $150 — cheap!).

### What's inside your FPGA (the building blocks)

| Building Block | What It Is | Like... | How Many You Have |
|----------------|-----------|---------|-------------------|
| **LUT** (Look-Up Table) | Tiny logic block that can do any simple yes/no decision | A light switch with rules | 20,800 |
| **Flip-Flop / Register** | A 1-bit memory cell that remembers a value between clock ticks | A sticky note | 41,600 |
| **DSP48** | A dedicated multiply-and-add calculator block | A pocket calculator | 90 |
| **BRAM** (Block RAM) | A small memory bank built into the chip | A notebook | 50 |

**The big idea of your project:** Use **25 of the 90 DSP calculators** to do all 25 kernel multiplications **at the same time**, in a single tick of the clock. That's 25× faster than doing them one by one.

---

## 1.5 What is a "clock" and "100 MHz"?

Every digital chip has a **clock** — an electronic heartbeat that goes tick-tick-tick. On each tick, the circuit does one step of work and passes results to the next part.

- **100 MHz** = 100 million ticks per second.
- Each tick lasts **10 nanoseconds** (10 billionths of a second). This is called the **clock period**.
- This means: in each 10 ns window, your circuit must finish its work and be ready for the next tick.

**Why does this matter?** If a piece of your circuit is too slow and can't finish its math within 10 ns, the chip **fails**. A huge part of your project was making sure everything finishes in time. (More on this in Part 3.)

---

# PART 2: YOUR ARCHITECTURE (The Design Plan)

Now that you know the basics, here's how your project is built. Think of it as an **assembly line in a factory**. Raw material (pixels) goes in one end, and a finished product (processed result) comes out the other. Each station does one job.

## 2.1 The Assembly Line (Top-Level View)

```
   PIXELS IN                                                    RESULT OUT
       │                                                            ▲
       ▼                                                            │
┌────────────┐   ┌────────────┐   ┌────────────┐   ┌──────┐   ┌──────────┐
│  STATION 1 │ → │  STATION 2 │ → │  STATION 3 │ → │ ReLU │ → │ STATION 5│
│  Sliding   │   │  25 DSP    │   │  Adder     │   │      │   │   Max    │
│  Window    │   │ Multipliers│   │  Tree      │   │      │   │  Pool    │
└────────────┘   └─────▲──────┘   └────────────┘   └──────┘   └──────────┘
 Builds the      Multiplies        Adds the 25      Throws     Picks the
 5×5 group       pixels by         products into    away       bigger of
 of pixels       kernel weights    one number       negatives  two numbers
                       │
                 ┌─────┴──────┐
                 │  Weight    │  ← supplies the 25 kernel numbers
                 │  BRAM      │
                 └────────────┘
```

Let's walk through each station as if you're a pixel travelling down the line.

---

## 2.2 STATION 1 — The Sliding Window (Getting 25 pixels ready)

**The problem it solves:** To do convolution, you need 25 pixels (a 5×5 square) available **at the same time**. But pixels arrive one at a time, like items on a conveyor belt. How do you collect 25 and present them together?

**The solution:** A **shift register** — think of it as a row of 25 boxes. Each clock tick:
1. Every pixel moves one box to the right.
2. A brand-new pixel drops into box 0.
3. The oldest pixel falls off the end and is discarded.

```
Tick 1:  [P0][__][__][__]...[__]   (first pixel arrives)
Tick 2:  [P1][P0][__][__]...[__]   (everything shifts, new one enters)
Tick 3:  [P2][P1][P0][__]...[__]
   ...
Tick 25: [P24][P23]...[P1][P0]     (now all 25 boxes are full!)
```

Once all 25 boxes are full, you have a complete 5×5 window ready to send to the multipliers. And here's the clever part: **each pixel automatically gets reused** in many windows as it slides through, so you never have to fetch it from memory twice. This saves enormous time.

**In your code this is the file `sliding_window_bram_row.v`.**

---

## 2.3 The Weight BRAM (The recipe book)

Before any multiplication can happen, the circuit needs the 25 kernel numbers (weights). These are stored in **BRAM** (the built-in notebook memory).

- At startup, the circuit reads the 25 weights out of BRAM one by one and copies them into 25 little registers (sticky notes) so they're instantly available.
- In your project, all 25 weights are simply the number **1**.
- This takes the first ~25 clock ticks after you turn the system on.

**Why store them in BRAM instead of LUTs?** BRAM is dedicated memory that doesn't "use up" your precious logic blocks, and it hands over data quickly. It keeps everything on the chip — no slow trips to external memory.

**In your code this is the file `weight_bram.v`.**

---

## 2.4 STATION 2 — The 25 DSP Multipliers (The star of the show)

This is the **most important** part of your whole project.

You have 25 pixels (from Station 1) and 25 weights (from BRAM). You need to multiply them in pairs:
```
pixel0 × weight0
pixel1 × weight1
pixel2 × weight2
   ...
pixel24 × weight24
```

**A normal computer does these 25 multiplications one after another** — 25 steps.

**Your design does all 25 AT ONCE**, in a single clock tick, because you have **25 separate DSP calculator blocks**, each handling one multiplication simultaneously.

```
   pixel0 ─┐                pixel1 ─┐               pixel24 ─┐
           ├─[DSP 0]→ m0            ├─[DSP 1]→ m1            ├─[DSP 24]→ m24
  weight0 ─┘               weight1 ─┘              weight24 ─┘
   
        ALL 25 HAPPENING IN THE SAME CLOCK TICK ────────────►
```

This 25× parallelism is **why FPGA hardware beats a CPU** for this task.

**The special trick:** In the code, each multiplication is tagged with `(* use_dsp = "yes" *)`. This is an instruction to the design software (Vivado): *"Use a real DSP calculator block for this, don't build it out of basic logic gates."* Without this tag, the software would waste ~900 logic blocks building clumsy multipliers. With it, you use 0 logic blocks and 25 efficient DSP blocks.

**In your code this is the file `conv5x5.v` (top part).**

---

## 2.5 STATION 3 — The Adder Tree (Adding 25 numbers FAST)

Now you have 25 multiplication results (m0 through m24). You need to add them all into **one** number.

### The naive (BAD) way:
Add them in a chain:
```
m0 + m1 = a
a + m2 = b
b + m3 = c
... 24 additions in a row
```
**Problem:** Each addition takes a little time. 24 additions chained together = a very long delay (~12 ns). But remember — you only have **10 ns** per clock tick! This is **too slow**. The chip would FAIL. ❌

### The smart (GOOD) way — a TREE:
Add them in **pairs, in parallel**, then add the results in pairs, and so on. Like a sports tournament bracket:

```
LEVEL 1 (12 additions happen at once):
m0+m1  m2+m3  m4+m5  m6+m7  m8+m9  m10+m11  ... = 12 results

LEVEL 2 (6 additions happen at once):
(m0+m1)+(m2+m3)  ... = 6 results

LEVEL 3 (3 additions): = 3 results

LEVEL 4 (2 additions): = 2 results

LEVEL 5 (1 addition): = 1 FINAL RESULT ✓
```

Instead of **24 steps in a row**, you now have only **5 levels**. Much shorter delay (~5 ns) — **fits within 10 ns**. The chip PASSES. ✓

```
        m0 m1 m2 m3 m4 m5  ......  m22 m23 m24
         \ /   \ /   \ /              \ /   |
LEVEL 1:  +     +     +     (12 of these)
           \   /       \   /
LEVEL 2:    +           +    (6 of these)
             \         /
LEVEL 3:      +   +   +      (3 of these)
               \ /   |
LEVEL 4:        +    +       (2 of these)
                 \  /
LEVEL 5:          +          = THE ANSWER
```

**This balanced tree was the single biggest engineering win in your project.** It turned a failing design into a working one.

**In your code this is the file `conv5x5.v` (the pipeline stages).**

---

## 2.6 STATION 4 — ReLU (Throwing away negatives)

**ReLU** stands for "Rectified Linear Unit." Despite the fancy name, it does ONE trivial thing:

> **If the number is negative, make it zero. If it's positive, leave it alone.**

```
Input:  -50  →  Output: 0
Input:   30  →  Output: 30
Input: -200  →  Output: 0
Input:  175  →  Output: 175
```

**Why do this?** In real CNNs, negative numbers usually mean "this feature isn't here," so we zero them out. It helps the network learn better. In hardware it's incredibly cheap — just check if the number is negative (look at one bit) and pick between the number or zero.

**In your code this is the file `relu.v`.**

---

## 2.7 STATION 5 — Max Pooling (Shrinking the data)

**Max Pooling** takes pairs of numbers and **keeps only the bigger one**:
```
Input pair: (30, 175)  →  Output: 175
Input pair: (90, 12)   →  Output: 90
```

**Why do this?**
1. It **halves** the amount of data (2 numbers in → 1 number out), making everything downstream faster.
2. It keeps the **strongest signal** (the biggest number = the most important feature).
3. It makes the network less sensitive to tiny shifts in the image.

**In your code this is the file `max_pool.v`.**

---

## 2.8 The "Assembly Line" Magic — Pipelining

Here's the beautiful part. All 5 stations work **at the same time**, each on a **different pixel**.

Think of a car wash with 5 bays. While car A is being dried, car B is being soaped, car C is being rinsed, etc. Every car is at a different stage, but all bays are busy.

```
Tick 5:  Window=pixel E | Multiply=pixel D | Adder=pixel C | ReLU=pixel B | Pool=pixel A
Tick 6:  Window=pixel F | Multiply=pixel E | Adder=pixel D | ReLU=pixel C | Pool=pixel B
Tick 7:  Window=pixel G | Multiply=pixel F | Adder=pixel E | ReLU=pixel D | Pool=pixel C
```

This is called **pipelining**. The result: after the line is full, you get **one finished output every single clock tick**. At 100 million ticks per second, that's blazing fast.

The registers (sticky-note memories) between each station are what make this possible — they "hold" each pixel's result so the next station can pick it up on the next tick.

---

# PART 3: YOUR IMPLEMENTATION (Turning the Plan Into a Real Chip)

You wrote your design in a language called **Verilog** (a "hardware description language" — it describes circuits, not software). Then a tool called **Vivado** turned your Verilog into an actual circuit on the FPGA.

## 3.1 The Build Process (4 steps)

```
STEP 1: Write Verilog     →  You describe the circuit in text files (.v)
STEP 2: Synthesis         →  Vivado converts your text into logic blocks
                             (figures out: "this needs 25 DSPs, 303 LUTs...")
STEP 3: Place & Route     →  Vivado physically arranges the blocks on the chip
                             and draws the wires connecting them
STEP 4: Bitstream         →  Vivado creates a .bit file — the "program" you
                             load onto the FPGA to make it become your circuit
```

## 3.2 Connecting to the Real Board (the XDC file)

The FPGA chip has hundreds of physical pins. You must tell Vivado which pin does what. This is done in the **XDC constraints file**:

```
Clock signal      → comes in on pin W5  (the board's 100 MHz heartbeat)
Reset button      → the center push button (pin U18)
Pixel input       → the 8 slide switches on the board (pins V17–W13)
Result output     → the 16 LEDs on the board (pins U16–L1)
```

So when you flip the switches, you're **manually feeding a pixel value** (0–255) into your circuit, and the **LEDs light up to show the result**. It's a hands-on demo you can hold in your hand.

**In your code this is the file `Basys-3-Master.xdc`.**

## 3.3 The "Wrapper" (connecting design to board)

The file `basys3_top.v` is the **outermost layer** that plugs your CNN circuit into the physical board buttons, switches, and LEDs.

It also contains a small but important safety circuit called a **reset synchronizer**. Here's why it's needed: when you press the reset button, your finger presses it at a totally random moment — it has no idea about the chip's clock ticks. If the button signal arrives at exactly the wrong instant, the chip can get "confused" (a glitch called **metastability**). The synchronizer is a 2-step buffer that cleans up the button press so it lines up neatly with the clock. Problem solved.

## 3.4 The Master Controller (the foreman)

The file `cnn_top.v` is the **boss** that wires all 5 stations together and enforces the rules. Its most important rule:

> **"Do NOT start processing pixels until all 25 weights are loaded!"**

Why? Early in development, there was a **bug**: the circuit started multiplying pixels before the weights had finished loading. It multiplied by garbage values and produced wrong answers. 

The fix: a flag called `weights_ready`. The pipeline only turns on when BOTH:
1. `weights_ready` = true (all 25 weights loaded), AND
2. `conv_valid` = true (real pixel data is flowing)

Only then does `enable_pipeline` switch on and processing begins. This is a classic hardware design lesson: **control the order of operations carefully.**

---

# PART 4: THE PROBLEMS YOU SOLVED (and why they matter)

These are the "war stories" — great to mention in your presentation because they show real engineering.

### Problem 1: "The chip was too slow" (Timing Failure) ⭐ MOST IMPORTANT
- **What happened:** The first design added all 25 numbers in a long chain. It took ~12 ns, but each clock tick is only 10 ns. Too slow → chip fails.
- **How you knew:** Vivado reported a **negative WNS**. (WNS = Worst Negative Slack = your timing safety margin. Negative = you missed the deadline.)
- **The fix:** The balanced **adder tree** (Part 2.5). Cut the delay to ~5 ns.
- **Result:** WNS became **+2.109 ns** (positive = you beat the deadline with room to spare). ✓

### Problem 2: "It started before it was ready" (Premature Start)
- **What happened:** Processing began before weights loaded → garbage output.
- **The fix:** The `weights_ready` flag (Part 3.4).

### Problem 3: "Random garbage at startup" (Unknown States)
- **What happened:** When the chip powers on, memory cells hold random values. In simulation these showed up as `X` (unknown) and corrupted the math.
- **The fix:** A **reset** that forces every memory cell to 0 at startup, giving a clean, known starting point.

### Problem 4: "Multipliers wasted too much space" (LUT-based math)
- **What happened:** Without the `use_dsp` tag, Vivado built multipliers out of ~900 basic logic blocks — wasteful and slow.
- **The fix:** The `(* use_dsp = "yes" *)` tag forced real DSP calculator blocks. Logic block usage dropped to just 303.

---

# PART 5: YOUR RESULTS (Proof It Works)

| What | Number | What It Means In Plain English |
|------|--------|-------------------------------|
| **LUTs used** | 303 of 20,800 (1.46%) | You used barely any basic logic — very efficient |
| **Registers used** | 448 of 41,600 (1.08%) | Very few memory cells used |
| **DSP blocks used** | 25 of 90 (27.78%) | Used exactly 25 calculators (one per multiply), as planned |
| **BRAM used** | 0.5 of 50 (1%) | Half a notebook for the 25 weights |
| **WNS** | +2.109 ns | You beat the 10 ns deadline with 2.1 ns to spare ✓ |
| **Max speed** | 126.7 MHz | Could actually run 27% faster than the 100 MHz target |
| **Throughput** | 6.2 GOP/s | 6.2 billion math operations per second |

**The headline:** Your design uses less than **2% of the chip's general resources** yet does **6.2 billion operations per second**. It proves a cheap student FPGA can do real CNN acceleration. 🎯

---

# PART 6: HOW TO EXPLAIN IT IN ONE MINUTE (for your presentation)

> "CNNs power modern image recognition, but their core operation — convolution — needs thousands of multiply-and-add operations that are too slow on a normal CPU and too power-hungry on a GPU.
>
> I built a custom hardware accelerator on a low-cost Basys3 FPGA that does convolution in a streaming pipeline. The key idea: I use 25 dedicated DSP multiplier blocks to compute all 25 kernel multiplications **simultaneously** in a single clock cycle, then sum them with a balanced adder tree that meets timing at 100 MHz.
>
> My design uses under 2% of the chip's logic, runs at up to 126 MHz, and delivers 6.2 billion operations per second. It shows that even a $150 student board can accelerate CNN convolution efficiently."

---

# PART 7: SIMPLE ANSWERS TO LIKELY QUESTIONS

**Q: In one line, what did you build?**
A: A custom circuit on an FPGA that does the convolution step of a CNN very fast by doing 25 multiplications at once.

**Q: Why is it fast?**
A: Because 25 hardware multipliers work in parallel (at the same time), instead of a CPU doing them one by one.

**Q: What was the hardest part?**
A: Making the math finish within the 10 ns clock window. I solved it by adding the 25 numbers using a balanced tree (5 levels) instead of a slow chain (24 levels).

**Q: What is a DSP block?**
A: A dedicated multiply-and-add calculator built into the FPGA. I used 25 of them.

**Q: What is BRAM?**
A: Built-in memory on the chip. I used it to store the 25 kernel weights.

**Q: What does ReLU do?**
A: Turns negative numbers into zero, leaves positives unchanged.

**Q: What does Max Pooling do?**
A: Keeps the bigger of every two numbers, shrinking the data by half.

**Q: What is WNS = 2.109 ns?**
A: My timing safety margin. Positive means my circuit comfortably finishes its work before each clock tick. Good.

**Q: What are the limits of your design?**
A: It does one convolution layer only, the weights are fixed at 1, and you feed pixels manually via switches. Future work: multiple layers, loadable weights, camera input.
