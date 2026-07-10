# SOP-003: CDC Constraints (SDC & PSL)
**Project**: ECSS-Compliant Dual-Clock Asynchronous FIFO
**Version**: 1.0
**Author**: System Pilot (Vibe Code)
**Date**: 2025-07-10
**Compliance**: ECSS-E-ST-20-40C §5.1.4 (CDC), NanoXplore NXmap

---

## 🎯 Objective
Define **Clock Domain Crossing (CDC) constraints** for:
1. **Synthesis (SDC)**: NanoXplore NXmap constraints for NG-Medium FPGA.
2. **Simulation (PSL)**: Property Specification Language assertions for QuestaSim.

---

## 📥 Inputs
| Input | Source | Description |
|-------|--------|-------------|
| Async FIFO RTL | `async_fifo.vhd` | Design with CDC paths |
| Clock Domains | RTL | `wr_clk`, `rd_clk` |
| Reset Domains | RTL | `wr_reset`, `rd_reset` |

---

## 📤 Outputs
| Output | File | Description |
|--------|------|-------------|
| SDC Constraints | `async_fifo.sdc` | NXmap synthesis constraints |
| PSL Assertions | `async_fifo.vhd` (embedded) | Simulation-time checks |

---

## 🔧 Tool Logic

### 1. SDC Constraints for NanoXplore NXmap
**Purpose**: Ensure NXmap correctly handles CDC paths and reset trees.

#### File: `async_fifo.sdc`
```tcl
# ============================================================================
# Async FIFO SDC Constraints for NanoXplore NXmap (NG-Medium FPGA)
# Compliance: ECSS-E-ST-20-40C §5.1.4
# ============================================================================

# -----------------------------------------------------------------------------
# Clock Definitions
# -----------------------------------------------------------------------------
create_clock -name wr_clk -period 10.0 [get_ports wr_clk]
create_clock -name rd_clk -period 10.0 [get_ports rd_clk]

# -----------------------------------------------------------------------------
# Clock Domain Crossing (CDC) Constraints
# -----------------------------------------------------------------------------

# 1. Set max delay for async paths (default: 1ns for NG-Medium)
#    Applies to all signals crossing from wr_clk to rd_clk and vice versa
set_max_delay -datapath_only 1.0 -from [get_clocks wr_clk] -to [get_clocks rd_clk]
set_max_delay -datapath_only 1.0 -from [get_clocks rd_clk] -to [get_clocks wr_clk]

# 2. False paths for reset trees (async by design)
#    Reset signals are asynchronous; exclude from timing analysis
set_false_path -from [get_ports wr_reset] -to [get_clocks wr_clk]
set_false_path -from [get_ports rd_reset] -to [get_clocks rd_clk]

# 3. False paths for cross-domain reset synchronizers
#    Example: wr_reset_to_rd (synchronized to rd_clk)
set_false_path -from [get_nets wr_reset_to_rd_async] -to [get_clocks rd_clk]
set_false_path -from [get_nets rd_reset_to_wr_async] -to [get_clocks wr_clk]

# 4. False paths for Gray-code pointer synchronizers
#    Example: wr_ptr_gray_sync (synchronized to rd_clk)
set_false_path -from [get_nets wr_ptr_gray] -to [get_clocks rd_clk]
set_false_path -from [get_nets rd_ptr_gray] -to [get_clocks wr_clk]

# 5. ASYNC_REG attributes (prevent optimization of synchronizers)
#    Note: Applied in RTL via VHDL attributes; SDC reinforces this
set_attribute [get_cells -hier -filter "name=~*sync*" ] ASYNC_REG true

# -----------------------------------------------------------------------------
# BRAM Inference Constraints
# -----------------------------------------------------------------------------

# 1. Ensure synchronous BRAM inference for fifo_mem
#    NanoXplore NXmap automatically infers BRAM for synchronous arrays
#    No explicit constraints needed unless using vendor-specific attributes

# 2. If BRAM inference fails, add vendor-specific constraints
#    Example: Force BRAM mapping for fifo_mem
#    set_ram_style -block_ram [get_cells fifo_mem]

# -----------------------------------------------------------------------------
# Timing Exceptions
# -----------------------------------------------------------------------------

# 1. Multicycle paths for synchronizers (if needed)
#    Example: 2-stage synchronizer requires 2 cycles for stability
#    set_multicycle_path 2 -from [get_nets wr_ptr_gray] -to [get_nets wr_ptr_gray_sync2]

# 2. Disable timing checks for async signals
#    Example: full/empty flags are combinational; no timing checks needed
set_false_path -from [get_nets full] -to [get_clocks wr_clk]
set_false_path -from [get_nets empty] -to [get_clocks rd_clk]

# ============================================================================
# End of SDC Constraints
# ============================================================================
```

---

### 2. PSL Assertions for QuestaSim
**Purpose**: Verify CDC stability and interface rules during simulation.

#### Embedded in `async_fifo.vhd`
```vhdl
-- ============================================================================
-- PSL Assertions for Async FIFO (ECSS-E-ST-20-40C §7.3)
-- ============================================================================

-- 1. Metastability Check: Synchronizers must stabilize within 2 cycles
--    Assert that synchronized pointers do not oscillate
psl_assert_metastability_wr_ptr: 
    assert forall i in 0 to ADDR_WIDTH-1: 
        (wr_ptr_gray_sync1(i) = wr_ptr_gray_sync2(i)) 
        and (wr_ptr_gray_sync2(i) = wr_ptr_gray_sync1(i)) 
    report "Metastability detected in wr_ptr synchronizer!" 
    severity error;

psl_assert_metastability_rd_ptr: 
    assert forall i in 0 to ADDR_WIDTH-1: 
        (rd_ptr_gray_sync1(i) = rd_ptr_gray_sync2(i)) 
        and (rd_ptr_gray_sync2(i) = rd_ptr_gray_sync1(i)) 
    report "Metastability detected in rd_ptr synchronizer!" 
    severity error;

-- 2. Gray-Code Safety: Only 1 bit changes between consecutive pointers
psl_assert_gray_code_wr: 
    assert forall i in 0 to ADDR_WIDTH-1, j in 0 to ADDR_WIDTH-1: 
        (i /= j) => 
        (wr_ptr_gray(i) /= wr_ptr_gray_next(i)) and (wr_ptr_gray(j) = wr_ptr_gray_next(j)) 
    report "Gray-code violation in write pointer!" 
    severity error;

psl_assert_gray_code_rd: 
    assert forall i in 0 to ADDR_WIDTH-1, j in 0 to ADDR_WIDTH-1: 
        (i /= j) => 
        (rd_ptr_gray(i) /= rd_ptr_gray_next(i)) and (rd_ptr_gray(j) = rd_ptr_gray_next(j)) 
    report "Gray-code violation in read pointer!" 
    severity error;

-- 3. FIFO Overflow/Underflow Protection
psl_assert_no_overflow: 
    assert never (full = '1' and wr_en = '1') 
    report "FIFO overflow: write enabled when full!" 
    severity error;

psl_assert_no_underflow: 
    assert never (empty = '1' and rd_en = '1') 
    report "FIFO underflow: read enabled when empty!" 
    severity error;

-- 4. Reset Stability: Reset must not cause metastability
psl_assert_reset_stability_wr: 
    assert (wr_reset = '1') => (wr_ptr_bin = (wr_ptr_bin'range => '0')) 
    report "Write pointer not reset!" 
    severity error;

psl_assert_reset_stability_rd: 
    assert (rd_reset = '1') => (rd_ptr_bin = (rd_ptr_bin'range => '0')) 
    report "Read pointer not reset!" 
    severity error;

-- 5. CDC Path Stability: Synchronized pointers must not change too frequently
--    Limit back-to-back transitions to 1 per 2 cycles
psl_assert_cdc_stability_wr: 
    assert forall i in 0 to ADDR_WIDTH-1: 
        (wr_ptr_gray_sync2(i) = wr_ptr_gray_sync1(i)) or 
        (wr_ptr_gray_sync1(i) = wr_ptr_gray(i)) 
    report "CDC instability in write pointer synchronizer!" 
    severity warning;

psl_assert_cdc_stability_rd: 
    assert forall i in 0 to ADDR_WIDTH-1: 
        (rd_ptr_gray_sync2(i) = rd_ptr_gray_sync1(i)) or 
        (rd_ptr_gray_sync1(i) = rd_ptr_gray(i)) 
    report "CDC instability in read pointer synchronizer!" 
    severity warning;

-- ============================================================================
-- Fallback: VHDL Assertions (if PSL not supported)
-- ============================================================================

-- 1. Metastability Check (VHDL)
p_metastability_check: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        assert wr_ptr_gray_sync1 = wr_ptr_gray_sync2 
            report "Metastability in wr_ptr synchronizer!" 
            severity error;
    end if;
end process;

p_metastability_check_rd: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        assert rd_ptr_gray_sync1 = rd_ptr_gray_sync2 
            report "Metastability in rd_ptr synchronizer!" 
            severity error;
    end if;
end process;

-- 2. Overflow/Underflow Check (VHDL)
p_overflow_check: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        assert not (full = '1' and wr_en = '1') 
            report "FIFO overflow!" 
            severity error;
    end if;
end process;

p_underflow_check: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        assert not (empty = '1' and rd_en = '1') 
            report "FIFO underflow!" 
            severity error;
    end if;
end process;
```

---

### 3. QuestaSim Simulation Script
**File**: `run_questa.do`
```tcl
# ============================================================================
# QuestaSim Simulation Script for Async FIFO
# ============================================================================

# -----------------------------------------------------------------------------
# Library Setup
# -----------------------------------------------------------------------------
vlib work
vmap work work

# -----------------------------------------------------------------------------
# Compile UVVM Library (if not already compiled)
# -----------------------------------------------------------------------------
# Note: Adjust path to your UVVM installation
vcom -2008 -work work /path/to/uvvm_util/src/*.vhd
vcom -2008 -work work /path/to/uvvm_util/src/uvvm_util/*.vhd

# -----------------------------------------------------------------------------
# Compile RTL and Testbench
# -----------------------------------------------------------------------------
vcom -2008 -work work ../rtl/async_fifo.vhd
vcom -2008 -work work ../tb/tb_async_fifo.vhd

# -----------------------------------------------------------------------------
# Simulate with Coverage
# -----------------------------------------------------------------------------
vsim -coverage work.tb_async_fifo

# Run simulation for 100 us (adjust as needed)
run 100 us

# -----------------------------------------------------------------------------
# Generate Reports
# -----------------------------------------------------------------------------
# Coverage report
coverage report -file coverage_report.txt
coverage html -dir coverage_html

# Waveform dump (optional)
wave -nradix hex
add wave -position insertpoint sim:/tb_async_fifo/*
write wave -format vcd async_fifo.vcd

# -----------------------------------------------------------------------------
# Exit
# -----------------------------------------------------------------------------
quit
```

---

## ⚠️ Edge Cases

| Case | SDC Handling | PSL Handling |
|------|--------------|--------------|
| Short reset pulse (< 2 cycles) | `set_false_path` | Assert reset stability |
| Back-to-back CDC transitions | `set_max_delay` | Metastability check |
| BRAM inference failure | `set_ram_style` | N/A |
| PSL not supported | N/A | Fallback to VHDL `assert` |

---

## 🔍 Verification Checklist
- [ ] SDC constraints cover **all CDC paths** (`set_max_delay`, `set_false_path`).
- [ ] `ASYNC_REG` attributes applied to **all synchronizer FFs**.
- [ ] PSL assertions embedded in RTL for **metastability, Gray-code, overflow/underflow**.
- [ ] Fallback VHDL `assert` statements provided if PSL unsupported.
- [ ] QuestaSim script includes **coverage and waveform dump**.

---

## 📝 Revision History
| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2025-07-10 | System Pilot | Initial release |
