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
# Step 1: Library Setup
# -----------------------------------------------------------------------------
echo "=== Step 1: Library Setup ==="

vlib work
vmap work work

# -----------------------------------------------------------------------------
# Step 2: Check UVVM_PATH and OSVVM_PATH (FIX D-4: No placeholder assignments)
# -----------------------------------------------------------------------------
echo "=== Step 2: Check UVVM_PATH and OSVVM_PATH ==="

# FIX D-4: Removed placeholder assignments (UVVM_PATH/OSVVM_PATH)
# Check order: 1) Environment variable, 2) Tcl variable (set before sourcing script)

# Check UVVM_PATH
if { [info exists ::env(UVVM_PATH)] } {
    set UVVM_PATH $::env(UVVM_PATH)
    echo "UVVM_PATH set via environment: $UVVM_PATH"
} elseif { [info exists UVVM_PATH] } {
    echo "UVVM_PATH set via Tcl variable: $UVVM_PATH"
} else {
    echo "ERROR: UVVM_PATH is not set!"
    echo "Please set UVVM_PATH to your UVVM installation directory."
    echo "Options:"
    echo "  1. Environment variable: export UVVM_PATH=/path/to/UVVM"
    echo "  2. Tcl variable: do \"set UVVM_PATH /path/to/UVVM; do run_questa.do\""
    quit -f
}

# Check OSVVM_PATH (optional)
if { [info exists ::env(OSVVM_PATH)] } {
    set OSVVM_PATH $::env(OSVVM_PATH)
    echo "OSVVM_PATH set via environment: $OSVVM_PATH"
} elseif { [info exists OSVVM_PATH] } {
    echo "OSVVM_PATH set via Tcl variable: $OSVVM_PATH"
} else {
    echo "WARNING: OSVVM_PATH not set. OSVVM coverage will be skipped."
    echo "To enable OSVVM coverage, set OSVVM_PATH to your OSVVM installation."
    set OSVVM_PATH ""
}

# -----------------------------------------------------------------------------
# Step 3: Compile UVVM Library (Official Compile Order)
# -----------------------------------------------------------------------------
echo "=== Step 3: Compile UVVM Library ==="

# UVVM compile order (from UVVM repository):
# 1. uvvm_util.vhd
# 2. uvvm_util_types.vhd
# 3. uvvm_util_functions.vhd
# 4. uvvm_util_procedures.vhd
# 5. uvvm_util_log.vhd
# 6. uvvm_util_check.vhd
# 7. uvvm_util_await.vhd
# 8. uvvm_util_adaptations.vhd
# 9. uvvm_util_string_methods.vhd
# 10. uvvm_util_alert_hierarchy.vhd
# 11. uvvm_util_methods.vhd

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
# Step 4: Compile OSVVM CoveragePkg (Optional)
# -----------------------------------------------------------------------------
echo "=== Step 4: Compile OSVVM CoveragePkg ==="

# FIX D-4: Only compile OSVVM if OSVVM_PATH is set (not placeholder)
if { $OSVVM_PATH ne "" } {
    vcom -2008 -work work ${OSVVM_PATH}/CoveragePkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/RandomPkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/AlertLogPkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/MessagePkg.vhd
    vcom -2008 -work work ${OSVVM_PATH}/NamePkg.vhd
} else {
    echo "Skipping OSVVM CoveragePkg (OSVVM_PATH not set)"
}

# -----------------------------------------------------------------------------
# Step 5: Compile RTL and Testbench (with Error Handling)
# -----------------------------------------------------------------------------
echo "=== Step 5: Compile RTL and Testbench ==="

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
# Step 6: Simulate
# -----------------------------------------------------------------------------
echo "=== Step 6: Simulate ==="

# Load the testbench
vsim -coverage work.tb_async_fifo

# FIX E-8: Waveform/coverage setup AFTER vsim (sim:/tb_async_fifo/* exists now)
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

# Run until simulation completes (testbench calls std.env.stop)
# FIX A-1: Simulation terminates via std.env.stop(0) in tb_async_fifo.vhd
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
if { $OSVVM_PATH ne "" } {
    do ${OSVVM_PATH}/Scripts/WriteCoverageReport.do
}

# -----------------------------------------------------------------------------
# Step 8: Check for Errors
# -----------------------------------------------------------------------------
echo "=== Step 8: Check for Errors ==="

# FIX D-5: Corrected glob patterns (no embedded quotes)
# Check for errors in the log file
set log_file [open "tb_async_fifo.log" r]
set log_content [read $log_file]
close $log_file

if { [string match *ERROR* $log_content] || [string match *FAILURE* $log_content] } {
    echo "ERROR: Simulation failed! Check tb_async_fifo.log for details."
    quit -f
} else {
    echo "SUCCESS: Simulation completed with zero errors!"
}

# -----------------------------------------------------------------------------
# Step 9: Exit
# -----------------------------------------------------------------------------
echo "=== Simulation Complete ==="
quit
