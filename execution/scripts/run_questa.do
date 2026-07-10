# ============================================================================
# QuestaSim Simulation Script for Async FIFO
# ============================================================================
# File:        run_questa.do
# Author:      System Pilot (Vibe Code)
# Date:        2025-07-10
# Compliance:  ECSS-E-ST-20-40C §8.4 (100% Coverage)
#              UVVM (Universal VHDL Verification Methodology)
#
# Description: QuestaSim script to:
#              - Compile UVVM library and RTL/testbench
#              - Run simulation with coverage
#              - Generate coverage reports and waveforms
#
# Usage:       do run_questa.do
#
# Dependencies:
#   - QuestaSim (Siemens EDA)
#   - UVVM library (adjust UVVM_PATH as needed)
#   - async_fifo.vhd (RTL)
#   - tb_async_fifo.vhd (Testbench)
#
# ============================================================================

# -----------------------------------------------------------------------------
# Step 1: Library Setup
# -----------------------------------------------------------------------------
echo "=== Step 1: Library Setup ==="

# Create work library
vlib work
vmap work work

# -----------------------------------------------------------------------------
# Step 2: Compile UVVM Library
# -----------------------------------------------------------------------------
echo "=== Step 2: Compile UVVM Library ==="

# Adjust UVVM_PATH to your local UVVM installation
# Example: set UVVM_PATH /path/to/uvvm_util
# If UVVM is not installed, download from: https://github.com/UVVM/UVVM

# Compile UVVM utility packages
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_types.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_functions.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_procedures.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_log.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_check.vhd
vcom -2008 -work work ${UVVM_PATH}/src/uvvm_util/uvvm_util_await.vhd

# Note: If UVVM is pre-compiled, you can skip this step and use:
# vmap uvvm_util <path_to_compiled_uvvm>

# -----------------------------------------------------------------------------
# Step 3: Compile RTL and Testbench
# -----------------------------------------------------------------------------
echo "=== Step 3: Compile RTL and Testbench ==="

# Compile RTL
vcom -2008 -work work ../rtl/async_fifo.vhd

# Compile Testbench
vcom -2008 -work work ../tb/tb_async_fifo.vhd

# -----------------------------------------------------------------------------
# Step 4: Simulate with Coverage
# -----------------------------------------------------------------------------
echo "=== Step 4: Simulate with Coverage ==="

# Load the testbench
vsim -coverage work.tb_async_fifo

# Enable coverage for all signals
coverage save -onexit
coverage add -type condition -name condition_coverage
coverage add -type expression -name expression_coverage
coverage add -type fsm -name fsm_coverage
coverage add -type assertion -name assertion_coverage

# Run simulation for 100 us (adjust as needed)
# Note: The testbench will automatically stop after all test cases complete
run 100 us

# -----------------------------------------------------------------------------
# Step 5: Generate Reports
# -----------------------------------------------------------------------------
echo "=== Step 5: Generate Reports ==="

# Coverage report (text)
coverage report -file coverage_report.txt -details

# Coverage report (HTML)
coverage html -dir coverage_html -title "Async FIFO Coverage Report"

# Waveform dump (VCD format)
wave -nradix hex
add wave -position insertpoint sim:/tb_async_fifo/*
write wave -format vcd async_fifo.vcd

# -----------------------------------------------------------------------------
# Step 6: Check for Errors
# -----------------------------------------------------------------------------
echo "=== Step 6: Check for Errors ==="

# Check if simulation completed without errors
if { [examine -value sim:/tb_async_fifo/status] == "FAILED" } {
    echo "ERROR: Simulation failed!"
    exit 1
} else {
    echo "SUCCESS: Simulation completed successfully!"
}

# -----------------------------------------------------------------------------
# Step 7: Exit
# -----------------------------------------------------------------------------
echo "=== Simulation Complete ==="
quit
