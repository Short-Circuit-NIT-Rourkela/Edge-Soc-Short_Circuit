# NPU Dataflow Architecture

## 1. Overview

The NPU is a 4×4 weight-stationary systolic-array accelerator designed for INT8 matrix multiplication.

It performs parallel multiply-accumulate (MAC) operations using Processing Elements (PEs), with INT32 accumulation to preserve intermediate results.

The fundamental matrix operation is:

C = A × B

where:

C[i][j] = Σ(A[i][k] × B[k][j])

## 2. Dataflow Architecture

The general dataflow is:

SRAM → SRAM Engine → Input Skew → Systolic Array → Accumulation Buffer → Writeback

### 2.1 SRAM

Stores input activations and weights.

The behavioral SRAM model provides a 32-bit read-data interface with a 12-bit address and synchronous read response.

### 2.2 SRAM Engine

Controls memory read requests and transfers retrieved data to the NPU datapath.

It generates:
- Memory read enable
- Read address
- Weight loading control
- Activation valid signals

### 2.3 Input Skew

Introduces appropriate delays between input activation streams.

This allows operands to reach their corresponding Processing Elements in the correct systolic sequence.

### 2.4 Systolic Array

The accelerator contains a 4×4 array of Processing Elements.

Each PE performs a signed INT8 multiplication and adds the result to an INT32 partial sum.

### 2.5 Accumulation Buffer

Stores intermediate accumulation results and combines partial sums as required by the computation schedule.

### 2.6 Writeback

Transfers completed output values from the datapath to the output interface.

## 3. Arithmetic Precision

| Operation | Data width |
|---|---|
| Activation | Signed INT8 |
| Weight | Signed INT8 |
| Multiplication | Signed 16-bit |
| Accumulation | Signed INT32 |

The MAC operation is:

ACC_next = ACC_current + (A × B)

## 4. Verification

The implementation has been tested using module-level and integrated testbenches.

Reported verification results:
- 115 integrated NPU regression tests passed.
- 1,184 output values checked.
- 65,536 exhaustive signed INT8 MAC operand pairs passed.
- Zero reported errors in these test runs.

## 5. Integration Considerations

The following interfaces must be coordinated before complete SoC integration:

- Memory read interface
- Activation and weight loading interface
- NPU start, busy and done signals
- Output writeback interface
- Register-map and control interface
- Clock and reset requirements

The final interface definitions must be confirmed against the integrated RTL.

## 6. Current Limitations

The standalone NPU verification does not by itself establish:
- Full Wishbone integration
- Full SoC-level operation
- End-to-end CNN inference
- Post-route FPGA timing closure
- Physical SRAM macro compatibility

These remain integration and implementation tasks.
