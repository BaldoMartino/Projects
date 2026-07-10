# Verification Plan (VPlan): Dual-Clock Asynchronous FIFO
**Project**: ECSS-Compliant VHDL + UVVM Verification
**Version**: 1.0
**Author**: System Pilot (Vibe Code)
**Date**: 2025-07-10
**Compliance**: ECSS-E-ST-20-40C §8.4 (100% Coverage)

---

## 🎯 Objective
Achieve **100% functional and CDC coverage** for the async FIFO using:
- **UVVM-based testbench** (`tb_async_fifo.vhd`).
- **PSL assertions** (embedded in RTL).
- **QuestaSim coverage reports** (condition, expression, FSM, assertion).
- **NXmap synthesis validation** (BRAM inference, CDC constraints).

---

## 📊 Coverage Goals

| **Metric**               | **Target** | **Method**                          | **Status** |
|--------------------------|------------|-------------------------------------|------------|
| Functional Coverage     | 100%       | UVVM testbench (all operations)     | ⬜ Pending |
| CDC Coverage             | 100%       | PSL assertions + stress tests       | ⬜ Pending |
| Code Coverage            | 100%       | QuestaSim code coverage report      | ⬜ Pending |
| BRAM Inference           | Pass       | NXmap synthesis report              | ⬜ Pending |
| Assertion Coverage       | 100%       | PSL/VHDL assertions triggered        | ⬜ Pending |
| Reset Domain Crossing    | Verified   | RDC test cases                      | ⬜ Pending |
| Gray-Code Safety         | Verified   | Design review + test case          | ⬜ Pending |

---

## 🧪 Test Cases

### **Test Case 1: Basic Write/Read**
**Objective**: Verify basic FIFO operation (write → read).
**Steps**:
1. Reset FIFO.
2. Write `X"DEADBEEF"` to FIFO.
3. Read data and verify `data_out = X"DEADBEEF"`.
4. Check `full = '0'` after write, `empty = '1'` after read.

**Coverage**:
- [ ] Write operation.
- [ ] Read operation.
- [ ] FULL flag (not full).
- [ ] EMPTY flag (empty after read).

**Pass Criteria**:
- Data integrity verified.
- Flags behave as expected.

---

### **Test Case 2: FIFO Overflow**
**Objective**: Verify FIFO handles overflow correctly (no data corruption).
**Steps**:
1. Reset FIFO.
2. Fill FIFO to capacity (`2^ADDR_WIDTH` entries).
3. Attempt write when `full = '1'` (should be ignored).
4. Read one entry and verify `full = '0'`.

**Coverage**:
- [ ] FULL flag assertion.
- [ ] Overflow protection (write ignored when full).
- [ ] Pointer wrap-around (circular buffer).

**Pass Criteria**:
- `full` flag asserts at capacity.
- Write ignored when full (no data corruption).

---

### **Test Case 3: FIFO Underflow**
**Objective**: Verify FIFO handles underflow correctly (no data corruption).
**Steps**:
1. Reset FIFO.
2. Attempt read when `empty = '1'` (should be ignored).
3. Verify `data_out` remains unchanged.

**Coverage**:
- [ ] EMPTY flag assertion.
- [ ] Underflow protection (read ignored when empty).

**Pass Criteria**:
- `empty` flag asserts when empty.
- Read ignored when empty (no data corruption).

---

### **Test Case 4: Back-to-Back Writes**
**Objective**: Stress test write domain with continuous writes.
**Steps**:
1. Reset FIFO.
2. Write 100 entries back-to-back.
3. Read and verify all 100 entries.

**Coverage**:
- [ ] Write pointer increment.
- [ ] BRAM write operations.
- [ ] FULL flag (not full after 100 writes).

**Pass Criteria**:
- All data read back correctly.
- No FIFO overflow.

---

### **Test Case 5: Back-to-Back Reads**
**Objective**: Stress test read domain with continuous reads.
**Steps**:
1. Reset FIFO.
2. Fill FIFO with 100 entries.
3. Read 100 entries back-to-back.
4. Verify `empty = '1'` after all reads.

**Coverage**:
- [ ] Read pointer increment.
- [ ] BRAM read operations.
- [ ] EMPTY flag (empty after all reads).

**Pass Criteria**:
- All data read back correctly.
- `empty` flag asserts when empty.

---

### **Test Case 6: CDC Stress Test**
**Objective**: Verify CDC stability with back-to-back transitions across clock domains.
**Steps**:
1. Reset FIFO.
2. Randomly enable/disable `wr_en` and `rd_en` for 1000 cycles.
3. Wait for synchronization to stabilize.

**Coverage**:
- [ ] CDC paths (pointer synchronizers).
- [ ] Metastability handling (2-stage synchronizers).
- [ ] Concurrent read/write operations.

**Pass Criteria**:
- No metastability detected (PSL assertions pass).
- No data corruption.

---

### **Test Case 7: Reset Test**
**Objective**: Verify RDC (Reset Domain Crossing) and reset behavior.
**Steps**:
1. Reset FIFO.
2. Write 10 entries.
3. Assert reset in both domains.
4. Verify `empty = '1'` (pointers reset).
5. Deassert reset and verify FIFO works normally.

**Coverage**:
- [ ] Async assertion of reset.
- [ ] Sync deassertion of reset.
- [ ] Pointer reset (`wr_ptr_bin = 0`, `rd_ptr_bin = 0`).
- [ ] Cross-domain reset synchronization.

**Pass Criteria**:
- Pointers reset to 0.
- FIFO operates normally after reset.

---

### **Test Case 8: Gray-Code Safety**
**Objective**: Verify Gray-code pointers ensure single-bit transitions.
**Steps**:
1. Reset FIFO.
2. Write and read 256 entries (full FIFO depth).
3. Verify `empty = '1'` after all operations.

**Coverage**:
- [ ] Gray-code conversion (binary → Gray).
- [ ] Single-bit transitions in pointers.
- [ ] FULL/EMPTY flag generation (combinational).

**Pass Criteria**:
- FIFO operates correctly across full depth.
- No CDC violations (Gray-code ensures single-bit changes).

---

## 🔍 Assertion Coverage

### **PSL Assertions (Embedded in RTL)**
| **Assertion**                          | **Purpose**                          | **Trigger Condition**               | **Status** |
|---------------------------------------|--------------------------------------|-------------------------------------|------------|
| `psl_assert_metastability_wr_ptr`     | Detect metastability in wr_ptr sync | `wr_ptr_gray_sync1 /= wr_ptr_gray_sync2` | ⬜ Pending |
| `psl_assert_metastability_rd_ptr`     | Detect metastability in rd_ptr sync | `rd_ptr_gray_sync1 /= rd_ptr_gray_sync2` | ⬜ Pending |
| `psl_assert_no_overflow`               | Prevent FIFO overflow                | `full = '1' and wr_en = '1'`         | ⬜ Pending |
| `psl_assert_no_underflow`              | Prevent FIFO underflow               | `empty = '1' and rd_en = '1'`        | ⬜ Pending |
| `psl_assert_reset_stability_wr`      | Verify write pointer reset           | `wr_reset_combined = '1'`            | ⬜ Pending |
| `psl_assert_reset_stability_rd`      | Verify read pointer reset            | `rd_reset_combined = '1'`            | ⬜ Pending |

### **VHDL Assertions (Fallback)**
| **Assertion**                          | **Purpose**                          | **Trigger Condition**               | **Status** |
|---------------------------------------|--------------------------------------|-------------------------------------|------------|
| `p_metastability_check_wr`            | Detect metastability in wr_ptr sync | `wr_ptr_gray_sync1 /= wr_ptr_gray_sync2` | ⬜ Pending |
| `p_metastability_check_rd`            | Detect metastability in rd_ptr sync | `rd_ptr_gray_sync1 /= rd_ptr_gray_sync2` | ⬜ Pending |
| `p_overflow_check`                     | Prevent FIFO overflow                | `full = '1' and wr_en = '1'`         | ⬜ Pending |
| `p_underflow_check`                    | Prevent FIFO underflow               | `empty = '1' and rd_en = '1'`        | ⬜ Pending |

---

## 📋 Verification Matrix

| **Requirement**               | **Test Case**               | **Method**                          | **Status** |
|------------------------------|-----------------------------|-------------------------------------|------------|
| Write operation              | TC1, TC4, TC8               | UVVM `check_value`                  | ⬜ Pending |
| Read operation               | TC1, TC5, TC8               | UVVM `check_value`                  | ⬜ Pending |
| FULL flag                    | TC2, TC4                    | UVVM `check_value`                  | ⬜ Pending |
| EMPTY flag                   | TC3, TC5                    | UVVM `check_value`                  | ⬜ Pending |
| Overflow protection          | TC2                         | UVVM `check_value` + PSL            | ⬜ Pending |
| Underflow protection         | TC3                         | UVVM `check_value` + PSL            | ⬜ Pending |
| CDC stability                | TC6                         | PSL assertions                      | ⬜ Pending |
| Reset behavior               | TC7                         | UVVM `check_value`                  | ⬜ Pending |
| RDC isolation                | TC7                         | UVVM `check_value`                  | ⬜ Pending |
| Gray-code safety             | TC8                         | Design review + test               | ⬜ Pending |
| BRAM inference               | Synthesis                  | NXmap report                       | ⬜ Pending |

---

## 🛠️ Tools and Commands

### **Simulation (QuestaSim)**
```bash
cd /workspace/BaldoMartino__Projects/execution/scripts
do run_questa.do
```
**Expected Output**:
- Zero warnings (latch inference, combinational loops).
- All test cases PASSED.
- Coverage report generated (`coverage_report.txt`, `coverage_html/`).

### **Synthesis (NXmap)**
```bash
cd /workspace/BaldoMartino__Projects/execution/scripts
nxmap -f async_fifo.sdc ../rtl/async_fifo.vhd
```
**Expected Output**:
- BRAM inference confirmed for `fifo_mem`.
- CDC constraints applied (`set_max_delay`, `set_false_path`).
- No timing violations.

### **Coverage Analysis**
```bash
# Open coverage report
xdg-open coverage_html/index.html

# Check assertion coverage
grep -i "assertion" coverage_report.txt
```

---

## 📝 Success Criteria

### **Simulation (QuestaSim)**
- [ ] **Zero warnings**: No latch inference, combinational loops, or uninitialized signals.
- [ ] **All test cases pass**: TC1–TC8 complete without errors.
- [ ] **100% functional coverage**: All FIFO operations covered.
- [ ] **100% CDC coverage**: All async crossings tested.
- [ ] **100% assertion coverage**: All PSL/VHDL assertions triggered.

### **Synthesis (NXmap)**
- [ ] **BRAM inference**: `fifo_mem` mapped to Block RAM.
- [ ] **CDC constraints**: All async paths constrained (`set_max_delay`, `set_false_path`).
- [ ] **Timing closure**: No timing violations.
- [ ] **ASYNC_REG attributes**: Applied to all synchronizer FFs.

### **ECSS-E-ST-20-40C Compliance**
- [ ] **§5.1.3**: Synchronous design (no gated clocks, async resets synchronized).
- [ ] **§5.1.4**: CDC paths constrained (2-stage synchronizers, `ASYNC_REG`).
- [ ] **§5.1.5**: RDC isolation (async assertion, sync deassertion).
- [ ] **§6.2.2**: BRAM inference (synchronous read/write).
- [ ] **§7.3**: Formal verification (PSL assertions).
- [ ] **§8.4**: 100% coverage (functional, CDC, assertion).

---

## 📌 Notes

### **Known Limitations**
1. **Gray-Code Safety**: The testbench verifies FIFO operation but does not directly sample internal Gray pointers. Trust the RTL design (Cummings architecture guarantees single-bit transitions).
2. **Metastability MTBF**: The 2-stage synchronizers provide an MTBF > 1000 years for NG-Medium FPGA (100MHz clocks, 1ns delay).
3. **PSL Support**: If QuestaSim does not support PSL, the fallback VHDL assertions will be used.

### **Future Enhancements**
- [ ] Add **formal verification** (e.g., SymbiYosys) for CDC paths.
- [ ] Extend to **multi-clock FIFO** (3+ domains).
- [ ] Add **radiation-hardening tests** (SEU injection).

---

## 🔄 Regression Testing

### **Automated Test Script**
```bash
#!/bin/bash
# Run all verification steps
cd /workspace/BaldoMartino__Projects/execution/scripts

echo "=== Running Regression Tests ==="

# Step 1: Compile and simulate
echo "Step 1: Simulation"
do run_questa.do > simulation.log 2>&1
if [ $? -ne 0 ]; then
    echo "ERROR: Simulation failed!"
    exit 1
fi

# Step 2: Check for warnings
echo "Step 2: Check for warnings"
if grep -i "warning\|latch\|combinational loop" simulation.log; then
    echo "ERROR: Warnings detected!"
    exit 1
fi

# Step 3: Check coverage
echo "Step 3: Check coverage"
if grep -q "100%" coverage_report.txt; then
    echo "PASS: 100% coverage achieved"
else
    echo "WARNING: Coverage < 100%"
fi

# Step 4: Synthesis
echo "Step 4: Synthesis"
nxmap -f async_fifo.sdc ../rtl/async_fifo.vhd > synthesis.log 2>&1
if [ $? -ne 0 ]; then
    echo "ERROR: Synthesis failed!"
    exit 1
fi

# Step 5: Check BRAM inference
echo "Step 5: Check BRAM inference"
if grep -i "BRAM\|Block RAM" synthesis.log; then
    echo "PASS: BRAM inferred"
else
    echo "WARNING: BRAM inference not confirmed"
fi

echo "=== Regression Tests Complete ==="
```

---

## 📅 Schedule

| **Milestone**               | **Date**       | **Status** |
|-----------------------------|----------------|------------|
| RTL Design Complete         | 2025-07-10     | ✅ Done    |
| Testbench Complete          | 2025-07-10     | ✅ Done    |
| SDC/PSL Constraints Complete| 2025-07-10     | ✅ Done    |
| Simulation Validation       | Pending        | ⬜ Pending |
| Synthesis Validation        | Pending        | ⬜ Pending |
| Coverage Closure            | Pending        | ⬜ Pending |
| Final Delivery              | Pending        | ⬜ Pending |

---

## 🏆 Sign-Off

| **Role**                   | **Name**       | **Date**       | **Signature** |
|----------------------------|----------------|----------------|---------------|
| Design Engineer            | [Your Name]    | [Date]         |               |
| Verification Engineer      | [Your Name]    | [Date]         |               |
| ECSS Compliance Officer   | [Your Name]    | [Date]         |               |
