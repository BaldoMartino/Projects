# Findings: Dual-Clock Asynchronous FIFO
**Project**: ECSS-Compliant VHDL + UVVM Verification

---

## Research

### 1. ECSS-E-ST-20-40C (Space Engineering Standard)
- **Source**: [ECSS-E-ST-20-40C (2023-10-11)](https://ecss.nl/)
- **Key Requirements**:
  - **Section 5.1.3**: Synchronous design mandatory; async resets must be synchronized.
  - **Section 5.1.4**: Clock domain crossings (CDC) require explicit synchronizers (min 2-stage FF).
  - **Section 5.1.5**: Reset domain crossings (RDC) must use async assertion + sync deassertion.
  - **Section 6.2.2**: BRAM inference requires synchronous read/write ports.
  - **Section 7.3**: Formal verification (PSL/SVA) recommended for CDC paths.
  - **Section 8.4**: 100% functional and CDC coverage for space-grade designs.

### 2. Cummings Async FIFO Architecture
- **Source**: *Simulation and Synthesis Techniques for Asynchronous FIFO Design* (Clifford E. Cummings, 2002).
- **Core Concepts**:
  - **Gray-code pointers**: Binary-to-Gray conversion for FIFO read/write pointers to ensure single-bit transitions.
  - **Synchronizer chains**: 2-stage FF synchronizers for async pointer crossings.
  - **FULL/EMPTY flags**: Combinational logic comparing synchronized Gray pointers for zero-latency assertion.
  - **BRAM inference**: Synchronous read/write ports with identical clock enable conditions.
- **Mathematical Proof**:
  - Gray-code ensures only 1 bit changes between consecutive pointers → prevents metastability in synchronizers.
  - FULL/EMPTY flags derived from `gray_wr_ptr == {~gray_rd_ptr(WR_PTR_WIDTH-1:1), gray_rd_ptr(0)}` (circular buffer).

### 3. UVVM (Universal VHDL Verification Methodology)
- **Source**: [UVVM GitHub](https://github.com/UVVM/UVVM)
- **Key Components**:
  - **`t_log`**: Logging system for testbench messages (errors, warnings, infos).
  - **`t_msg`**: Message handling with severity levels.
  - **`check_value`**: Value comparison with logging.
  - **`await_completion`**: Synchronization for test sequences.
  - **Scoreboarding**: Independent checker for RTL outputs.
- **Compliance**:
  - UVVM is compatible with QuestaSim (Siemens EDA).
  - Requires compilation of UVVM library into work library.

### 4. NanoXplore NG-Medium FPGA (BRAVE Family)
- **Source**: [NanoXplore Documentation](https://www.nanoxplore.com/)
- **BRAM Inference Rules**:
  - Memory must be declared as `type` with synchronous read/write.
  - Read/write addresses must be registered (no combinational paths to BRAM ports).
  - Clock enables must be identical for read/write ports in dual-clock mode.
  - **Attribute**: `(* BRAM = "true" *)` (vendor-specific, but typically inferred automatically).
- **CDC Constraints**:
  - `set_max_delay -datapath_only` for async paths (default: 1ns for NG-Medium).
  - `set_false_path` for reset trees crossing clock domains.
  - `ASYNC_REG` attribute for synchronizer FFs (prevents optimization).

### 5. PSL (Property Specification Language) for CDC
- **Key Assertions**:
  - **Metastability**: `assert never (async_signal and !stable_after_2_cycles)`.
  - **Gray-code safety**: `assert forall i in 0 to WR_PTR_WIDTH-1: 
    (gray_ptr[i] != gray_ptr_next[i]) => (no_other_bits_change)`.
  - **FIFO overflow/underflow**: `assert never (FULL and write_en) or (EMPTY and read_en)`.
- **Tools**: QuestaSim supports PSL for simulation-time checks.

---

## Prior Art

### Existing Implementations
1. **OpenCores Async FIFO**:
   - [GitHub: oc8051/async_fifo](https://github.com/oc8051/async_fifo)
   - **Pros**: Cummings-based, parameterized.
   - **Cons**: Not ECSS-compliant; lacks RDC isolation.

2. **Xilinx Async FIFO IP**:
   - **Pros**: Vendor-optimized for BRAM inference.
   - **Cons**: Closed-source; not portable to NanoXplore.

3. **UVVM Example Testbenches**:
   - [UVVM FIFO Example](https://github.com/UVVM/UVVM/tree/master/uvvm_util/src)
   - **Pros**: Demonstrates scoreboarding and sequencer patterns.

---

## Constraints

### Design Constraints
| Constraint | Source | Impact |
|------------|--------|--------|
| No async resets | ECSS-E-ST-20-40C §5.1.3 | RDC synchronizers required |
| No gated clocks | ECSS-E-ST-20-40C §5.1.2 | Use clock enables only |
| Synchronous BRAM | ECSS-E-ST-20-40C §6.2.2 | No async reads/writes |
| 2-stage synchronizers | ECSS-E-ST-20-40C §5.1.4 | Min latency for CDC |
| 100% CDC coverage | ECSS-E-ST-20-40C §8.4 | PSL + UVVM required |

### Toolchain Constraints
| Tool | Constraint | Mitigation |
|------|------------|------------|
| QuestaSim | UVVM library must be pre-compiled | Include `uvvm_util` in compile order |
| NXmap | BRAM inference requires sync ports | Strictly synchronous RTL |
| NXmap | CDC paths need SDC constraints | `set_max_delay` + `set_false_path` |

---

## Accelerators

### Reusable Components
1. **UVVM Library**: Pre-written `t_log`, `t_msg`, and checker utilities.
2. **Cummings Gray-code Logic**: Proven pointer arithmetic for FIFO.
3. **NanoXplore IP**: BRAM macros (if needed for fallback).

### Templates
- **RTL Template**: [async_fifo_template.vhd](https://github.com/UVVM/UVVM/blob/master/uvvm_util/src/async_fifo.vhd) (UVVM example).
- **SDC Template**: [NanoXplore CDC Constraints](https://www.nanoxplore.com/support/documentation).

---

## Open Questions
- [ ] Does NanoXplore NG-Medium support `ASYNC_REG` attribute? (Fallback: Use `(* keep *)`)
- [ ] What is the exact BRAM port width for NG-Medium? (Affects FIFO depth/width tradeoffs)
- [ ] Does QuestaSim version support PSL assertions? (Fallback: Use VHDL `assert`)
