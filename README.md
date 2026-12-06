<div align="center">

# ⚡ EdgeSoC-Mini

### A RISC-V Edge-AI SoC for Autonomous Robotics

*A student-scale take on Qualcomm Dragonwing-class robotics chips: CPU + INT8 NPU + sensor peripherals, taken from RTL to simulation, FPGA, a real robot, and GDSII.*

![RISC-V](https://img.shields.io/badge/ISA-RISC--V%20RV32IMC-F9A825?style=for-the-badge&logo=riscv&logoColor=white)
![Verilog](https://img.shields.io/badge/RTL-Verilog%20%2F%20SystemVerilog-E53935?style=for-the-badge)
![INT8 NPU](https://img.shields.io/badge/NPU-INT8%20Systolic%20Array-8E24AA?style=for-the-badge)
![Wishbone](https://img.shields.io/badge/Bus-Wishbone%20B4-1E88E5?style=for-the-badge)

![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![PyTorch](https://img.shields.io/badge/PyTorch-EE4C2C?style=for-the-badge&logo=pytorch&logoColor=white)
![NumPy](https://img.shields.io/badge/NumPy-013243?style=for-the-badge&logo=numpy&logoColor=white)
![C](https://img.shields.io/badge/C-00599C?style=for-the-badge&logo=c&logoColor=white)
![C++](https://img.shields.io/badge/C++-00599C?style=for-the-badge&logo=cplusplus&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?style=for-the-badge&logo=ubuntu&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)
![Git](https://img.shields.io/badge/Git-F05032?style=for-the-badge&logo=git&logoColor=white)

![Verilator](https://img.shields.io/badge/Sim-Verilator-00BFA5?style=flat-square)
![Icarus](https://img.shields.io/badge/Sim-Icarus%20Verilog-009688?style=flat-square)
![cocotb](https://img.shields.io/badge/Verif-cocotb-FF6F00?style=flat-square)
![GTKWave](https://img.shields.io/badge/Waves-GTKWave-3F51B5?style=flat-square)
![OpenLane](https://img.shields.io/badge/ASIC-OpenLane-4CAF50?style=flat-square)
![SKY130](https://img.shields.io/badge/PDK-SKY130%20%2F%20GF180-2E7D32?style=flat-square)
![Yosys](https://img.shields.io/badge/Synth-Yosys-607D8B?style=flat-square)
![KLayout](https://img.shields.io/badge/Layout-KLayout-795548?style=flat-square)
![FPGA](https://img.shields.io/badge/FPGA-Tang%20Nano%2020K-D32F2F?style=flat-square)
![Arty](https://img.shields.io/badge/FPGA-Arty%20A7--35T-B71C1C?style=flat-square)

![Status](https://img.shields.io/badge/status-in%20development-orange?style=flat-square)
![Team](https://img.shields.io/badge/team-8%20members-blue?style=flat-square)
![License](https://img.shields.io/badge/license-MIT%20%2F%20Apache--2.0-green?style=flat-square)
![Open Source EDA](https://img.shields.io/badge/EDA%20tools-100%25%20free-brightgreen?style=flat-square)

**Team Short Circuit · NIT Rourkela · B.Tech 3rd Year · October 2026**

</div>

---

## 📑 Table of Contents

1. [Overview](#-overview)
2. [Motivation](#-motivation-what-we-copy-and-what-we-dont)
3. [Objectives and Scope](#-objectives-and-scope)
4. [System Architecture](#-system-architecture)
5. [Memory Map](#-memory-map)
6. [Detailed Design](#-detailed-design)
7. [Verification Plan](#-verification-plan)
8. [FPGA Prototyping](#-fpga-prototyping)
9. [ASIC Flow](#-asic-flow-openlane)
10. [Robot Demo](#-robot-demo)
11. [Repository Structure](#-repository-structure)
12. [Getting Started](#-getting-started)
13. [Team](#-team)
14. [Timeline](#-timeline-24-weeks)
15. [Cost Breakdown](#-cost-breakdown)
16. [Risks and Mitigation](#-risks-and-mitigation)
17. [Evaluation Metrics](#-evaluation-metrics)
18. [Team Practices and Contributing](#-team-practices-and-contributing)
19. [Future Scope](#-future-scope)
20. [Learning Resources](#-learning-resources)

---

## 🔭 Overview

Modern robotics chips combine a CPU, an AI accelerator (NPU), sensor interfaces and power management on one die. **EdgeSoC-Mini** is a student-scale version of that idea:

- 🧠 A small **RISC-V** System-on-Chip built around an open-source core
- 🚀 A custom **INT8 neural-network accelerator** (systolic array), the main original contribution
- 🔌 Robot-control **peripherals** (UART, GPIO, timer, SPI, I2C, PWM, camera)
- ✅ Verified in **simulation**, prototyped on a low-cost **FPGA**
- 🤖 Used to drive a real **mini robot** that reacts to what its camera sees
- 🏭 Taken through the open-source **RTL-to-GDSII** flow (OpenLane)

> All EDA tools are free. Hardware budget: about **₹18,500 (lean)** to **₹62,500 (with an ASIC shuttle slot)**.

---

## 🎯 Motivation: What We Copy and What We Don't

We cannot build a 2nm chip, but we can learn the same architecture and the same design flow.

| Industry feature (Dragonwing-class) | Our student-scale version |
|---|---|
| Multi-core Arm/Oryon CPU | Single open-source RISC-V **RV32IMC** core |
| NPU with tens of TOPS | **4x4 to 8x8 INT8 systolic array** (about 1.6 to 6.4 GOPS peak) |
| Camera ISP | Camera capture, crop and downscale to **32x32 grayscale** |
| Sensor hub and motor control | I2C, SPI, PWM, GPIO, timer, UART peripherals |
| Advanced process node | FPGA prototype plus **SKY130 / GF180** open PDK |
| Secure boot, modem, power management | Out of scope (future work) |

---

## 🏁 Objectives and Scope

### Objectives

1. Design and integrate a complete SoC (CPU + bus + memory + peripherals + accelerator).
2. Design a parameterizable INT8 systolic-array accelerator and show at least a **10x speedup** over CPU-only inference.
3. Train, quantize and deploy a small CNN on the SoC.
4. Verify every block with self-checking testbenches and measure coverage.
5. Prototype on FPGA and demonstrate a robot that reacts to what its camera sees.
6. Run the full RTL-to-GDSII flow with a clean DRC/LVS report and publish the results.

### Scope

| ✅ In scope | ❌ Out of scope |
|---|---|
| RTL design, verification, FPGA prototype, firmware, ML model, robot demo, OpenLane physical design, documentation | Writing a CPU from scratch, custom analog blocks, high-speed interfaces (DDR, PCIe), secure boot, wireless connectivity |

> ⚠️ **Honest note on tape-out:** a 64 KB SRAM plus CPU may be too large for a free or low-cost shuttle. The plan is to take the full SoC to GDSII in OpenLane and, if funding and a shuttle slot are available, fabricate only the accelerator plus peripherals as a smaller design.

---

## 🧩 System Architecture

```
 ┌────────┐   ┌─────────┐   ┌──────────────┐
 │ Camera │──▶│ Capture │──▶│ Frame buffer │──┐
 └────────┘   └─────────┘   └──────────────┘  │
                                              ▼
 ┌───────────────┐      Wishbone        ┌───────────┐
 │ RISC-V CPU    │◀════════════════════▶│    NPU    │
 │ (bus master)  │   interconnect       │ (MAC arr) │
 └───────┬───────┘                      └─────┬─────┘
         │                                    │ result register
   ┌─────┴──────┬───────────┬──────────┐      │
   ▼            ▼           ▼          ▼      ▼
 Boot ROM     SRAM     Peripherals   Firmware reads class
                       UART GPIO     ──▶ PWM motor driver
                       Timer SPI
                       I2C PWM
```

**Data flow:** Camera → capture block → frame buffer → NPU (conv/dense layers using MAC array) → result register → CPU firmware → PWM motor driver.

**Safety layer:** Ultrasonic and IR sensors are read through GPIO/timers and can **override the AI decision**.

---

## 🗺️ Memory Map

| Address | Block | Size / note |
|---|---|---|
| `0x0000_0000` | Boot ROM + SRAM | 64 KB (instructions + data) |
| `0x1000_0000` | UART | Debug console, 115200 baud |
| `0x1000_1000` | GPIO | Sensors, LEDs, buttons |
| `0x1000_2000` | Timer | Ultrasonic echo timing, scheduling |
| `0x1000_3000` | SPI | IMU / display |
| `0x1000_4000` | I2C | MPU6050 IMU |
| `0x1000_5000` | PWM | 4 channels, motor speed and direction |
| `0x1000_6000` | Camera capture | Frame control and status |
| `0x2000_0000` | NPU registers | Control, status, layer config |
| `0x2001_0000` | NPU weight/activation SRAM | 16 to 32 KB |

> 🔒 The memory map is **frozen early** to avoid integration bugs between sub-teams.

---

## 🛠️ Detailed Design

### 🔹 CPU
- Open-source core: **PicoRV32** (smallest, easiest) or **Ibex** (more realistic pipeline), configured as **RV32IMC**.
- Team work is integration, interrupts, boot and firmware, not rewriting the core.

### 🔹 Bus and Memory
- Single-master **Wishbone B4** interconnect with address decoder and simple arbiter.
- SRAM from FPGA block RAM (prototype) and OpenRAM or a flop-based macro (ASIC). Kept small so OpenLane closes timing.

### 🔹 AI Accelerator (main original contribution)

| Item | Detail |
|---|---|
| Architecture | Weight-stationary systolic array, parameterizable **N x N** (start 4x4, scale to 8x8) |
| Precision | INT8 inputs and weights, 32-bit accumulators |
| Post-processing | Bias add, requantization (shift and clamp), ReLU |
| Interface | Memory-mapped registers plus a small DMA-style engine streaming tiles from NPU SRAM |
| Peak throughput | `N x N MACs x 2 ops x clock`: **1.6 GOPS** (4x4) or **6.4 GOPS** (8x8) at 50 MHz |
| Convolution | Lowered to matrix multiplication (im2col in firmware first, hardware later as stretch) |

### 🔹 Peripherals
UART, GPIO, timer, SPI, I2C, 4-channel PWM and a camera capture block (parallel DVP interface for OV7670/OV2640-class cameras). Each peripheral has a **register map document** and a **driver header**.

### 🔹 Firmware and Software Stack
Bare-metal C with the RISC-V GCC toolchain: startup code, linker script, drivers, a tiny inference runtime that configures NPU layers, and the robot control loop. A **CPU-only reference** is kept so speedup is measured fairly.

### 🔹 ML Model
- Tiny CNN (about **10K to 30K parameters**) trained in Python (PyTorch or TensorFlow) on **32x32 grayscale** images.
- Recognises 3 to 4 printed cards: **STOP, LEFT, RIGHT, GO**.
- Quantized to INT8 (post-training or QAT), exported as C arrays or hex files.
- A **bit-exact Python golden model** is used to check the RTL.
- Fallback: small MLP using ultrasonic and IR readings if the camera path slips.

---

## ✅ Verification Plan

| Level | Method | Tools |
|---|---|---|
| Unit | Self-checking testbenches per block (MAC, PE, array, each peripheral) | Verilator, Icarus Verilog, cocotb |
| Accelerator | Compare RTL output to Python golden model for random and real layers | cocotb + NumPy |
| Bus | Random read/write traffic, address decode and error cases | cocotb |
| System | Run real firmware in simulation: boot, UART print, run inference | Verilator |
| Formal (stretch) | Assertions on bus protocol and FSM safety | SymbiYosys |
| Regression | Every git push runs all tests automatically | GitHub Actions |

**Targets:** at least **90% line coverage** on the accelerator and bus, and **zero known failing tests** at each milestone.

---

## 🔌 FPGA Prototyping

| Board | Role | Notes |
|---|---|---|
| **Sipeed Tang Nano 20K** | Primary | Low cost, open-source toolchain, 4x4 array, smaller SRAM |
| **Digilent Arty A7-35T** (or any lab Xilinx board) | Upgrade | Allows 8x8 array and higher clock |

Record LUT/FF/BRAM/DSP usage, maximum clock and power estimate for the report. Debug with a 24 MHz logic analyzer clone and the UART console.

---

## 🏭 ASIC Flow (OpenLane)

1. Synthesize with **Yosys**, floorplan, place, route and generate **GDSII** with **OpenLane** on SkyWater **SKY130** (or GF180MCU).
2. Iterate on utilization, clock period and floorplan until timing, DRC and LVS are clean.
3. Report area, estimated power, timing slack and a GDS screenshot (**KLayout**).
4. Submit the accelerator and peripheral block to a low-cost shuttle (for example Tiny Tapeout, or an Indian academic route such as MeitY ChipIN / SMDP-C2S if the institute is a member). Check access with VLSI faculty and HoD first.

---

## 🤖 Robot Demo

**Hardware:** 2WD or 4WD chassis, motor driver (TB6612 or L298N), 2 to 3 ultrasonic sensors, IR line sensors, IMU, camera, 2x 18650 battery pack with buck converters.

**Behaviour:** the robot is shown a card (STOP, LEFT, RIGHT, GO) and acts accordingly. The ultrasonic safety layer **always stops the robot** if an obstacle is closer than a set distance, whatever the AI says.

**Demo metrics:** classification accuracy, frames per second, latency from frame to motor command.

---

## 📁 Repository Structure

```
Edge-Soc-Short_Circuit/
├── cpu/        # PicoRV32/Ibex wrapper, boot ROM, top-level integration
├── bus/        # Wishbone interconnect, decoder, arbiter
├── mem/        # SRAM wrappers
├── periph/     # uart/ gpio/ timer/ spi/ i2c/ pwm/ camera/
├── npu/        # mac/ pe/ array/ ppu/ controller/
├── fw/         # startup, linker script, drivers, runtime, main.c
├── ml/         # training, quantization, golden model
├── verif/      # cocotb tests, Verilator system testbench
├── docs/       # architecture doc, register maps, project log
├── .github/    # workflows, PR template, CODEOWNERS
└── README.md
```

Every block ships with a `README.md`, interface description and test instructions before it is called done.

---

## 🚀 Getting Started

### 1. Clone

```bash
git clone https://github.com/Short-Circuit-NIT-Rourkela/Edge-Soc-Short_Circuit.git
cd Edge-Soc-Short_Circuit
```

### 2. Environment

Use **Ubuntu 22.04/24.04**, or **WSL2 with Ubuntu** on Windows. Keep the repo inside the Linux filesystem (`~/`), not under `/mnt/c/`.

```bash
sudo apt update
sudo apt install -y git build-essential make cmake autoconf automake flex bison ccache libfl2 libfl-dev zlib1g-dev help2man perl python3 python3-pip python3-venv gtkwave iverilog gawk wget curl
```

### 3. Python environment

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install cocotb numpy pytest matplotlib
pip install torch torchvision --index-url https://download.pytorch.org/whl/cpu
```

### 4. Toolchain checks

```bash
verilator --version      # 5.x recommended
iverilog -V
gtkwave --version
riscv64-unknown-elf-gcc --version
python -c "import numpy, torch, cocotb; print('python stack OK')"
```

### 5. Smoke test

Simulate a simple counter in Verilator, view the waveform in GTKWave, and run a cocotb test on Icarus (see `docs/SETUP.md`).

---

## 👥 Team

Every member has a **primary role** and a **backup partner** so progress never depends on one person. Review duties rotate weekly.

| # | Role | Responsibilities | Backup |
|---|---|---|---|
| 1 | 🧭 Project lead and system architect | Architecture, memory map, integration, schedule, final report | 7 |
| 2 | 🧠 CPU and SoC integration | RISC-V core, boot ROM, interrupts, top-level wiring | 3 |
| 3 | 🚌 Bus and memory | Wishbone interconnect, SRAM wrappers, arbitration | 2 |
| 4 | ⚙️ Accelerator RTL | PE, systolic array, control FSM, post-processing unit | 5 |
| 5 | 🧪 ML and software | Model training, quantization, golden model, inference runtime | 4 |
| 6 | 🔌 Peripherals, sensors and robot | UART/SPI/I2C/PWM/camera RTL, sensor drivers, robot build | 8 |
| 7 | ✅ Verification and CI | Testbenches, coverage, GitHub Actions regression | 1 |
| 8 | 🏭 Physical design and FPGA bring-up | Constraints, FPGA implementation, OpenLane flow, timing closure | 6 |

> ✏️ Replace the numbers with names and GitHub handles, for example `1 → @username`.

---

## 📅 Timeline (24 Weeks)

| Phase | Weeks | Goals | Milestone |
|---|---|---|---|
| 0. Setup | 1-2 | Learn tools, set up git, pick cores, finalize architecture | Architecture document approved |
| 1. Base SoC | 3-6 | CPU + SRAM + UART + GPIO + bus working in simulation | "Hello World" over UART in sim |
| 2. Peripherals + FPGA | 7-10 | Timer, PWM, SPI, I2C; port base SoC to FPGA | SoC boots on FPGA, LED/UART demo |
| 3. Accelerator | 9-16 | MAC, PE, array, controller; golden model match; integrate over bus | Matrix multiply correct on NPU |
| 4. ML and software | 9-18 | Train model, quantize, runtime, camera capture | Model runs on SoC with correct output |
| 5. Robot integration | 17-20 | Camera + NPU + motors + safety layer | Robot reacts to cards |
| 6. ASIC flow | 17-22 | OpenLane on SoC and accelerator, fix timing/DRC | Clean GDSII reports |
| 7. Wrap-up | 23-24 | Final report, demo video, poster, open-source release | Final presentation |

Phases 3, 4 and 6 overlap on purpose because different members own them.

---

## 💰 Cost Breakdown

Prices are approximate estimates in Indian rupees. Check current prices on Robu.in, Robocraze, ThinkRobotics, Amazon India or AliExpress, and ask your lab which items it already has.

### Lean plan (Tang Nano 20K path)

| Item | Qty | Est. cost (₹) |
|---|---|---|
| Sipeed Tang Nano 20K FPGA board (dev + spare/robot) | 2 | 8,000 |
| Robot chassis kit (2WD/4WD with motors, wheels) | 1 | 1,500 |
| Motor driver (TB6612 / L298N) | 1 | 300 |
| Ultrasonic sensors HC-SR04 | 3 | 300 |
| IR line/obstacle sensors | 2 sets | 300 |
| MPU6050 IMU | 1 | 250 |
| Camera module (OV7670 / OV2640) | 1 | 500 |
| 18650 cells, holder, charger | 2 + 1 | 1,200 |
| Buck converter modules | 2 | 300 |
| USB-UART adapter + 24 MHz logic analyzer clone | 1 + 1 | 700 |
| Breadboards, jumpers, headers, soldering consumables | - | 1,000 |
| Level shifters and connectors | - | 500 |
| Printing, poster, report binding | - | 2,000 |
| **Subtotal** | | **16,850** |
| Contingency (about 10%) | | 1,700 |
| **Lean total** | | **about ₹18,550** (about ₹2,300 per member) |

### Recommended plan (larger FPGA, custom PCB, shuttle slot)

| Item | Est. cost (₹) |
|---|---|
| Lean plan subtotal | 16,850 |
| Digilent Arty A7-35T (skip if the lab has a Xilinx board) | 17,000 |
| Custom carrier/breakout PCB (small batch) | 3,000 |
| Shuttle / tape-out fee for accelerator block (placeholder, verify current pricing) | 20,000 |
| **Subtotal** | **56,850** |
| Contingency (10%) | 5,685 |
| **Recommended total** | **about ₹62,500** (about ₹7,800 per member) |

### Zero-cost items
Yosys, nextpnr / Gowin tools, OpenLane, OpenRAM, KLayout, Verilator, Icarus Verilog, cocotb, GTKWave, RISC-V GCC, PyTorch, GitHub. **No paid licence needed.**

### Ways to reduce or fund the cost
- Borrow FPGA boards and sensors from the department lab or electronics club.
- Apply to the NIT innovation/entrepreneurship cell, IEEE or IETE student branch, or department project grants.
- Seek faculty-guided access to institute programmes for chip fabrication.
- Ask local companies or alumni for small sponsorship in return for a project credit.

---

## 🧰 Tools and Technology Stack

| Area | Tool |
|---|---|
| RTL language | Verilog / SystemVerilog |
| Simulation | Verilator, Icarus Verilog, GTKWave |
| Verification | cocotb, SymbiYosys (stretch) |
| FPGA | Gowin EDA or open-source Apicula flow; Vivado for Arty |
| ASIC | Yosys, OpenLane, OpenROAD, KLayout, SKY130 / GF180 PDK |
| Software | RISC-V GNU toolchain, C, Python, PyTorch/TensorFlow, NumPy |
| Collaboration | GitHub (issues, pull requests, Actions), Notion or Trello |

---

## ⚠️ Risks and Mitigation

| Risk | Impact | Mitigation |
|---|---|---|
| Accelerator does not fit the small FPGA | 🔴 High | Parameterize array size; start at 4x4; use the Arty board if needed |
| Integration bugs between teams | 🔴 High | Freeze register map early; weekly integration build; CI regression |
| Camera timing problems | 🟠 Medium | Start with ultrasonic/IR MLP fallback; test the camera in isolation first |
| OpenLane timing or DRC failures | 🟠 Medium | Reduce SRAM size, relax clock, start physical design early on small blocks |
| Shuttle slot or funding unavailable | 🟠 Medium | Treat tape-out as stretch; GDSII sign-off reports still count as a full result |
| One member unavailable | 🟠 Medium | Backup partner for every role; documentation updated weekly |
| Component delivery delays | 🟢 Low | Order in week 1; keep spares of cheap sensors |

---

## 📊 Evaluation Metrics

| Metric | Target |
|---|---|
| Model accuracy (INT8, test set) | 90% or higher |
| NPU speedup versus CPU-only inference | 10x or higher |
| FPGA clock | 50 MHz or higher |
| RTL coverage (accelerator and bus) | 90% or higher |
| End-to-end latency (frame to motor command) | Under 200 ms |
| OpenLane result | Timing met, DRC and LVS clean |
| Robot demo | Correct reaction to all cards, safe stop on obstacle |

### 📦 Deliverables
Architecture document, register map and driver documentation, RTL repository, testbenches and coverage report, trained and quantized model, firmware, FPGA bitstream and demo, OpenLane reports and GDSII, robot demo video, final report and poster, open-source GitHub release.

---

## 🤝 Team Practices and Contributing

- One repository with a **folder per block**, **mandatory pull-request review**, and CI that runs all simulations.
- **No direct pushes to `main`.** Work on branches such as `npu/mac-unit` or `periph/uart`.
- Keep PRs small (a day or two of work) with commit messages like `bus: add address decoder`.
- Weekly 1-hour sync (progress, blockers, integration status) and a short demo every two weeks.
- Keep a **project log** (decisions, bugs, measurements). It becomes the final report.

```bash
git checkout -b <block>/<short-description>
# make changes, add tests
git add <files>
git commit -m "<block>: what changed"
git push -u origin <block>/<short-description>
# open a Pull Request on GitHub and request review
```

---

## 🔮 Future Scope

- Hardware im2col and DMA for faster convolutions
- INT4 and mixed-precision support
- Clock gating and power gating with measured power savings
- Hardware security (AES engine, secure boot)
- A second core or a vector extension
- A larger shuttle or an analog sensor front-end (ADC/LDO) as a mixed-signal extension

---

## 📚 Learning Resources

| Topic | Resource |
|---|---|
| RISC-V | Official RISC-V specification summary, PicoRV32 / Ibex repositories |
| Digital design | Harris and Harris, *Digital Design and Computer Architecture* (RISC-V edition) |
| Systolic arrays | Google TPU architecture papers, Gemmini documentation |
| Open-source ASIC | OpenLane and OpenROAD docs, Zero to ASIC Course, SkyWater PDK docs |
| Verification | cocotb documentation and examples |
| TinyML | Harvard TinyML course, TensorFlow Lite for Microcontrollers examples |

---

## 📄 License

Released under the **MIT** or **Apache-2.0** license (see `LICENSE`).

<div align="center">

**Built with ❤️ by Team Short Circuit, NIT Rourkela**

</div>
