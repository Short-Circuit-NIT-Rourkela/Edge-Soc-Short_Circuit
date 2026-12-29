### Exhaustive Signed INT8 MAC Verification

**Testbench:** `tb_mac_exhaustive.v`

**Objective:** Verify all possible signed INT8 operand combinations.

**Test coverage:**
- Input A: -128 to +127
- Input B: -128 to +127
- Total combinations: 65,536
- Expected result: Signed 16-bit multiplication, accumulated into a 32-bit register.
- Accumulator cleared before each test.

**Results:**

| Metric | Result |
|---|---:|
| Total test cases | 65,536 |
| Passed | 65,536 |
| Failed | 0 |

**Status:** PASS

All possible signed INT8 operand pairs produced the expected multiplication result.
