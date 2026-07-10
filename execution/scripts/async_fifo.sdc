# ============================================================================
# Async FIFO SDC Constraints for NanoXplore NXmap
# ============================================================================
# File:        async_fifo.sdc
# Author:      System Pilot (Vibe Code)
# Date:        2025-07-10
# Compliance:  ECSS-E-ST-20-40C §5.1.4 (CDC)
#              NanoXplore NXmap (NG-Medium FPGA)
#
# Description: Synthesis constraints for the async FIFO, including:
#              - Clock definitions
#              - CDC constraints (set_max_delay, set_false_path)
#              - Reset domain crossing (RDC) constraints
#              - BRAM inference constraints
#              - ASYNC_REG attributes for synchronizers
#
# Usage:       nxmap -f async_fifo.sdc async_fifo.vhd
#
# ============================================================================

# -----------------------------------------------------------------------------
# Clock Definitions
# -----------------------------------------------------------------------------
# Define write and read clock domains
create_clock -name wr_clk -period 10.0 [get_ports wr_clk]
create_clock -name rd_clk -period 10.0 [get_ports rd_clk]

# -----------------------------------------------------------------------------
# Clock Domain Crossing (CDC) Constraints
# -----------------------------------------------------------------------------

# 1. Set max delay for async paths (default: 1ns for NG-Medium)
#    Applies to all signals crossing from wr_clk to rd_clk and vice versa
#    Compliance: ECSS-E-ST-20-40C §5.1.4 (CDC paths must be constrained)
set_max_delay -datapath_only 1.0 -from [get_clocks wr_clk] -to [get_clocks rd_clk]
set_max_delay -datapath_only 1.0 -from [get_clocks rd_clk] -to [get_clocks wr_clk]

# 2. False paths for reset trees (async by design)
#    Reset signals are asynchronous; exclude from timing analysis
#    Compliance: ECSS-E-ST-20-40C §5.1.5 (RDC)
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

# 5. False paths for synchronized pointer signals
set_false_path -from [get_nets wr_ptr_gray_sync1] -to [get_clocks rd_clk]
set_false_path -from [get_nets wr_ptr_gray_sync2] -to [get_clocks rd_clk]
set_false_path -from [get_nets rd_ptr_gray_sync1] -to [get_clocks wr_clk]
set_false_path -from [get_nets rd_ptr_gray_sync2] -to [get_clocks wr_clk]

# -----------------------------------------------------------------------------
# Reset Domain Crossing (RDC) Constraints
# -----------------------------------------------------------------------------

# 1. False paths for RDC synchronizer chains
set_false_path -from [get_nets wr_reset_to_rd_sync1] -to [get_clocks rd_clk]
set_false_path -from [get_nets wr_reset_to_rd_sync2] -to [get_clocks rd_clk]
set_false_path -from [get_nets rd_reset_to_wr_sync1] -to [get_clocks wr_clk]
set_false_path -from [get_nets rd_reset_to_wr_sync2] -to [get_clocks wr_clk]

# -----------------------------------------------------------------------------
# BRAM Inference Constraints
# -----------------------------------------------------------------------------

# 1. Ensure synchronous BRAM inference for fifo_mem
#    NanoXplore NXmap automatically infers BRAM for synchronous arrays
#    with registered addresses and synchronous read/write.
#    No explicit constraints needed unless using vendor-specific attributes.

# 2. If BRAM inference fails, uncomment the following line:
# set_ram_style -block_ram [get_cells fifo_mem]

# -----------------------------------------------------------------------------
# Timing Exceptions
# -----------------------------------------------------------------------------

# 1. Multicycle paths for synchronizers (if needed)
#    Example: 2-stage synchronizer requires 2 cycles for stability
#    Uncomment if timing analysis requires it:
# set_multicycle_path 2 -from [get_nets wr_ptr_gray] -to [get_nets wr_ptr_gray_sync2]
# set_multicycle_path 2 -from [get_nets rd_ptr_gray] -to [get_nets rd_ptr_gray_sync2]

# 2. Disable timing checks for async signals
#    Example: full/empty flags are combinational; no timing checks needed
set_false_path -from [get_nets full] -to [get_clocks wr_clk]
set_false_path -from [get_nets empty] -to [get_clocks rd_clk]

# 3. Disable timing checks for data_in/data_out (async by design)
set_false_path -from [get_ports data_in] -to [get_clocks rd_clk]
set_false_path -from [get_ports data_out] -to [get_clocks wr_clk]

# -----------------------------------------------------------------------------
# ASYNC_REG Attributes
# -----------------------------------------------------------------------------

# Apply ASYNC_REG to all synchronizer flip-flops to prevent synthesis optimization
# Compliance: ECSS-E-ST-20-40C §5.1.4 (synchronizers must not be optimized)
set_attribute [get_cells -hier -filter "name=~*sync*" ] ASYNC_REG true

# Explicitly set ASYNC_REG for known synchronizer signals
set_attribute [get_cells -hier -filter "name=~*wr_ptr_gray_sync*" ] ASYNC_REG true
set_attribute [get_cells -hier -filter "name=~*rd_ptr_gray_sync*" ] ASYNC_REG true
set_attribute [get_cells -hier -filter "name=~*wr_reset_to_rd_sync*" ] ASYNC_REG true
set_attribute [get_cells -hier -filter "name=~*rd_reset_to_wr_sync*" ] ASYNC_REG true

# -----------------------------------------------------------------------------
# Clock Uncertainty (Optional)
# -----------------------------------------------------------------------------

# If clock jitter is a concern, uncomment and adjust the following:
# set_clock_uncertainty 0.1 [get_clocks wr_clk]
# set_clock_uncertainty 0.1 [get_clocks rd_clk]

# ============================================================================
# End of SDC Constraints
# ============================================================================
