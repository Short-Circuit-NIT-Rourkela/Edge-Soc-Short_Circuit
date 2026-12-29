## FPGA Synthesis and Timing Results:

**Target FPGA:** Xilinx Artix-7 XC7A35T  
**Tool:** Xilinx Vivado 2014.1  
**Architecture:** 4×4 INT8 systolic-array NPU

### Resource Utilization:

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Slice LUTs | 769 | 20,800 | 3.69% |
| Slice Registers | 1,069 | 41,600 | 2.56% |
| DSP48E1 | 16 | 90 | 17.77% |
| Block RAM | 0 | 50 | 0% |

### DSP Inference:

Synthesis inferred 16 DSP48E1 blocks for the 4×4 processing-element array, indicating successful mapping of the multiplication datapath to FPGA DSP resources.

### Timing Analysis:

- Worst Negative Slack (WNS): +14.005 ns
- Total Negative Slack (TNS): 0 ns
- Worst Hold Slack (WHS): +0.277 ns
- Total Hold Slack (THS): 0 ns
- Failing endpoints: 0

All user-specified timing constraints were reported as met.

### Integration Note:

The current standalone NPU synthesis reports 225 bonded I/O ports against 106 available FPGA I/O pins. The final SoC integration should connect internal NPU interfaces through the system bus and use an appropriate FPGA top-level wrapper.

### Verification:

The NPU regression testbench completed 115 tests successfully, checking 1,184 values with zero errors.

Additional MAC exhaustive testing and individual module testbenches are maintained in the simulation directory.
