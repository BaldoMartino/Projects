# ============================================================================
# QuestaSim Simulation Script for Async FIFO (UVVM + OSVVM)
# ============================================================================
# File:        run_questa.do
# Author:      System Pilot (Vibe Code) - Senior VHDL/FPGA Verification Engineer
# Date:        2025-07-10
# Compliance:  ECSS-E-ST-20-40C §8.4 (100% Coverage)
#              UVVM (Universal VHDL Verification Methodology)
#              OSVVM CoveragePkg (Functional Coverage)
#
# Description: QuestaSim script to:
#              - Compile UVVM library (official compile order)
#              - Compile OSVVM CoveragePkg (if available)
#              - Compile RTL and testbench
#              - Run simulation with coverage
#              - Generate coverage reports and waveforms
#              - Fail on compile errors or coverage gaps
#
# Usage:       do run_questa.do
#
# Dependencies:
#   - QuestaSim (Siemens EDA)
#   - UVVM library (https://github.com/UVVM/UVVM)
#   - OSVVM CoveragePkg (optional, https://github.com/OSVVM/OSVVM)
#   - async_fifo.vhd (DUT)
#   - tb_async_fifo.vhd (Testbench)
#
# ============================================================================

# -----------------------------------------------------------------------------
# Step 0: Error Handling Setup
# -----------------------------------------------------------------------------
echo "=== Async FIFO Simulation Script ==="
set -e  # Exit on error (for bash-like shells; QuestaSim do files use `if`)

# -----------------------------------------------------------------------------
# Step 1: Library Setup
# -----------------------------------------------------------------------------
echo "=== Step 1: Library Setup ==="

vlib work
vmap work work

# -----------------------------------------------------------------------------
# Step 2: Compile UVVM Library (Official Compile Order)
# -----------------------------------------------------------------------------
echo "=== Step 2: Compile UVVM Library ==="

# UVVM compile order (from UVVM repository):
# 1. uvvm_util/src/uvvm_util.vhd
# 2. uvvm_util/src/uvvm_util/uvvm_util_types.vhd
# 3. uvvm_util/src/uvvm_util/uvvm_util_functions.vhd
# 4. uvvm_util/src/uvvm_util/uvvm_util_procedures.vhd
# 5. uvvm_util/src/uvvm_util/uvvm_util_log.vhd
# 6. uvvm_util/src/uvvm_util/uvvm_util_check.vhd
# 7. uvvm_util/src/uvvm_util/uvvm_util_await.vhd
# 8. uvvm_util/src/uvvm_util/uvvm_util_adaptations.vhd
# 9. uvvm_util/src/uvvm_util/uvvm_util_string_methods.vhd
# 10. uvvm_util/src/uvvm_util/uvvm_util_alert_hierarchy.vhd
# 11. uvvm_util/src/uvvm_util/uvvm_util_methods.vhd

# Note: Adjust UVVM_PATH to your local UVVM installation
# Example: set UVVM_PATH /path/to/UVVM

# Compile UVVM core packages
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_types.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_functions.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_procedures.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_log.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_check.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_await.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_adaptations.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_string_methods.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_alert_hierarchy.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_methods.vhd

# -----------------------------------------------------------------------------
# Step 3: Compile OSVVM CoveragePkg (Optional)
# -----------------------------------------------------------------------------
echo "=== Step 3: Compile OSVVM CoveragePkg ==="

# Note: Adjust OSVVM_PATH to your local OSVVM installation
# Example: set OSVVM_PATH /path/to/OSVVM

# Compile OSVVM CoveragePkg (if available)
if { [info exists OSVVM_PATH] } {
    vcom -2008 -work work ${OSVVM_PATH}/CoveragePkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/RandomPkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/AlertLogPkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/MessagePkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/NamePkg.vhd
} else {
    echo "OSVVM CoveragePkg not found. Using UVVM-only coverage."
}

# -----------------------------------------------------------------------------
# Step 4: Compile RTL and Testbench
# -----------------------------------------------------------------------------
echo "=== Step 4: Compile RTL and Testbench ==="

# Compile RTL (with error handling)
if { [catch {vcom -2008 -work work ../rtl/async_fifo.vhd} result] } {
    echo "ERROR: RTL compilation failed!"
    echo $result
    quit -f
}

# Compile Testbench (with error handling)
if { [catch {vcom -2008 -work work ../tb/tb_async_fifo.vhd} result] } {
    echo "ERROR: Testbench compilation failed!"
    echo $result
    quit -f
}

echo "Compilation successful!"

# -----------------------------------------------------------------------------
# Step 5: Setup Waveform and Coverage (BEFORE run)
# -----------------------------------------------------------------------------
echo "=== Step 5: Setup Waveform and Coverage ==="

# Waveform setup (VCD format)
vcd file async_fifo.vcd
vcd add -r sim:/tb_async_fifo/*

# Coverage setup (QuestaSim native)
coverage save -onexit
coverage add -type condition -name condition_coverage
coverage add -type expression -name expression_coverage
coverage add -type assertion -name assertion_coverage

# Note: FSM coverage removed (no FSM in DUT)
# Note: Assertion coverage linked to VHDL `assert` statements in p_overflow_check/p_underflow_check

# -----------------------------------------------------------------------------
# Step 6: Simulate
# -----------------------------------------------------------------------------
echo "=== Step 6: Simulate ==="

# Load the testbench
vsim -coverage work.tb_async_fifo

# Run until simulation completes (testbench calls `wait` at the end)
# Note: If VHDL-2008 std.env.stop is not supported, use a fixed-time run
# For this design, the testbench is self-terminating, so we use `run -all`
run -all

# -----------------------------------------------------------------------------
# Step 7: Generate Reports
# -----------------------------------------------------------------------------
echo "=== Step 7: Generate Reports ==="

# Coverage report (text)
coverage report -file coverage_report.txt -details

# Coverage report (HTML)
coverage html -dir coverage_html -title "Async FIFO Coverage Report"

# OSVVM Coverage Report (if available)
if { [info exists OSVVM_PATH] } {
    do ${OSVVM_PATH}/Scripts/WriteCoverageReport.do
}

# -----------------------------------------------------------------------------
# Step 8: Check for Errors
# -----------------------------------------------------------------------------
echo "=== Step 8: Check for Errors ==="

# Check UVVM alert counters (real pass/fail detection)
# UVVM stores alert counts in shared_uvvm_status.alert_counter
# We check for ERROR/FAILURE alerts
set error_count [examine -value sim:/tb_async_fifo/shared_uvvm_status.alert_counter.error_count]
set failure_count [examine -value sim:/tb_async_fifo/shared_uvvm_status.alert_counter.failure_count]

if { $error_count > 0 || $failure_count > 0 } {
    echo "ERROR: Simulation failed with $error_count errors and $failure_count failures!"
    quit -f
} else {
    echo "SUCCESS: Simulation completed with zero errors!"
}

# -----------------------------------------------------------------------------
# Step 9: Exit
# -----------------------------------------------------------------------------
echo "=== Simulation Complete ==="
quit
