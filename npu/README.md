# EdgeSoC-Mini NPU

![Verilog](https://img.shields.io/badge/Verilog-HDL-8A2BE2?style=for-the-badge&logo=v&logoColor=white)
![Vivado](https://img.shields.io/badge/Vivado-xsim-ED1C24?style=for-the-badge&logo=amd&logoColor=white)
![Icarus](https://img.shields.io/badge/Icarus-Verilog-0A9EDC?style=for-the-badge)
![Yosys](https://img.shields.io/badge/Yosys-synth%20check-2E8B57?style=for-the-badge)
![FPGA](https://img.shields.io/badge/Target-Artix--7%2035T-FF8C00?style=for-the-badge&logo=amd&logoColor=white)
![RISC-V](https://img.shields.io/badge/RISC--V-host%20(planned)-283272?style=for-the-badge&logo=riscv&logoColor=white)

A signed INT8 matrix multiplier built around a 4×4 systolic array, with 32-bit accumulation.
It computes `C = A × W` to speed up the convolution and dense layers of the EdgeSoC-Mini CNN.

## Block diagram

```mermaid
flowchart LR
    MEM[(SRAM)] --> ENG[sram_engine]
    CTRL[npu_tile_controller] --> ENG
    ENG --> SKEW[input_skew]
    ENG -->|weights| ARR[systolic_array 4x4]
    SKEW --> ARR
    ARR --> ALIGN[output_align]
    ALIGN --> ACC[accum_buffer]
    CTRL --> ACC
    ACC --> OUT[INT32 results]
```

## Modules

| File | Role |
|---|---|
| `mac.v` | Standalone 8×8 MAC (not used inside the PE) |
| `pe.v` | Processing element: holds a weight, multiplies, adds the partial sum |
| `systolic_array.v` | N×N grid of PEs |
| `systolic_array_2x2.v` | 2×2 version of the array |
| `input_skew.v` / `output_align.v` | Stagger the inputs and realign the outputs |
| `npu_datapath.v` | Skew, array and align together |
| `accum_buffer.v` | Adds the results of successive K tiles |
| `sram_engine.v` | Fetches weights and activations |
| `npu_tile_controller.v` | Steps through the K tiles |
| `writeback_engine.v` | Writes words to SRAM (not yet connected in `npu_top`) |
| `sram_model.v` | Memory model for simulation |
| `npu_top.v` | Top level |

## Interface (`npu_top`)

| Signal | Dir | Description |
|---|---|---|
| `clk`, `rst` | in | Clock, synchronous active-high reset |
| `start` | in | Pulse to begin |
| `weight_base`, `act_base` | in | 12-bit word addresses |
| `num_k_tiles` | in | K / 4, at least 1 |
| `num_vectors` | in | M, 1 to 4 |
| `busy`, `done`, `error` | out | Status; `done` is a one-cycle pulse |
| `rd_en`, `rd_addr` | out | SRAM read request |
| `rd_data`, `rd_valid` | in | 32-bit SRAM response |
| `result_addr` | in | Result row, 0 to 3 |
| `result_out` | out | Four INT32 values; column 0 in bits 31:0 |

## Memory layout

Each word holds four signed bytes, lowest index in the lowest byte.

- Weights: `weight_base + k` holds `W[k][0..3]`.
- Activations: `act_base + t*M + r` holds `A[r][4t .. 4t+3]` for tile `t`.

If K is not a multiple of 4, pad with zeros.

## Run the tests

From the folder containing `rtl/` and `behav/`:

```bash
for t in behav/tb_*.v; do
  m=$(basename $t .v)
  iverilog -g2012 -s $m -o $m.out rtl/*.v $t && vvp $m.out
done
```

Check each log for `PASSED`; the loop does not stop on a failed test.

## Status

- [x] 11 testbenches pass in Icarus Verilog
- [ ] Exhaustive MAC testbench (65,536 pairs)
- [ ] N=8 testbench (`npu_top` is fixed at N=4)
- [ ] Add missing `tb_npu_boundary.v`
- [ ] Vivado DSP, utilization and 50 MHz timing reports
- [ ] Performance counters
- [ ] Bus interface and post-processing (bias, shift, clamp, ReLU)
