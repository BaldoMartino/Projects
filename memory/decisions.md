# Decisions: Dual-Clock Asynchronous FIFO
**Project**: ECSS-Compliant VHDL + UVVM Verification

---

## Architectural Choices

### 1. FIFO Architecture: Cummings Gray-Code Pointers
**Decision**: Use Cummings-style Gray-code pointers for read/write addresses.
**Reasoning**:
- Guarantees single-bit transitions between consecutive pointers → minimizes metastability risk in synchronizers.
- Enables combinational FULL/EMPTY flag generation (zero-latency).
- Proven in space-grade designs (ECSS-E-ST-20-40C §5.1.4 recommends Gray coding for async crossings).
**Alternatives Considered**:
- Binary pointers: Require additional synchronizer stages for multi-bit changes → higher latency and metastability risk.
- One-hot pointers: Area-inefficient for large FIFOs.

### 2. Synchronizer Depth: 2-Stage Flip-Flop Chains
**Decision**: 2-stage FF synchronizers for all async crossings (pointers, flags).
**Reasoning**:
- ECSS-E-ST-20-40C §5.1.4 mandates min 2-stage for CDC.
- MTBF (Mean Time Between Failures) for 2-stage synchronizers in NG-Medium FPGA:
  - `MTBF = (e^(T * f_clk)) / (f_clk * f_data * T)`
  - For `T = 1ns` (NG-Medium default), `f_clk = 100MHz`, `f_data = 50MHz` → MTBF > 1000 years.
- **Attribute**: `ASYNC_REG` applied to synchronizer FFs to prevent synthesis optimization.
**Alternatives Considered**:
- 3-stage synchronizers: Higher MTBF but unnecessary for NG-Medium (2-stage suffices per vendor guidelines).

### 3. Reset Domain Crossing (RDC): Async Assertion, Sync Deassertion
**Decision**: 
- **Write Domain Reset**: Async assertion (direct), sync deassertion (2-stage synchronizer to read domain).
- **Read Domain Reset**: Async assertion (direct), sync deassertion (2-stage synchronizer to write domain).
**Reasoning**:
- ECSS-E-ST-20-40C §5.1.5: "Reset signals crossing clock domains must use asynchronous assertion and synchronous deassertion."
- Prevents reset metastability during deassertion (critical for space-grade reliability).
- Ensures clean initialization of FIFO pointers in both domains.
**Alternatives Considered**:
- Fully synchronous resets: Requires global reset tree → violates "no shared async resets" rule.
- Pulse synchronizers: Complex and unnecessary for reset signals.

### 4. Memory Implementation: Synchronous BRAM Inference
**Decision**: Use synchronous read/write ports with registered addresses for BRAM inference.
**Reasoning**:
- ECSS-E-ST-20-40C §6.2.2: "Memory accesses must be synchronous for radiation-hardened designs."
- NanoXplore NG-Medium infers BRAM when:
  - Memory is declared as `type` with synchronous read/write.
  - Addresses are registered (no combinational paths).
  - Clock enables are identical for dual-clock mode.
- **Width/Depth Tradeoff**: 
  - **Width**: Match data bus width (e.g., 32-bit).
  - **Depth**: Power of 2 (e.g., 256 entries) for efficient BRAM mapping.
**Alternatives Considered**:
- Distributed RAM: Not suitable for large FIFOs; may not meet timing.
- Vendor IP: Closed-source; not portable.

### 5. FULL/EMPTY Flag Generation: Combinational Gray-Code Comparison
**Decision**: Generate FULL/EMPTY flags combinationaly from synchronized Gray pointers.
**Reasoning**:
- Zero-latency flag assertion (critical for high-speed operation).
- Gray-code ensures only 1 bit differs between consecutive pointers → safe for combinational logic.
- **FULL Condition**: `gray_wr_ptr == {~gray_rd_ptr(WR_PTR_WIDTH-1:1), gray_rd_ptr(0)}` (circular buffer).
- **EMPTY Condition**: `gray_wr_ptr == gray_rd_ptr`.
**Alternatives Considered**:
- Registered flags: Adds 1-cycle latency.
- Counter-based flags: Requires additional arithmetic logic → higher area.

### 6. Verification: UVVM + PSL
**Decision**: Use UVVM for testbench + PSL for assertions.
**Reasoning**:
- UVVM provides structured scoreboarding, logging, and sequencer patterns.
- PSL enables formal-like checks for CDC paths (QuestaSim supports PSL).
- **Coverage Goals**:
  - 100% functional coverage (all FIFO operations: write, read, overflow, underflow).
  - 100% CDC coverage (all async crossings tested with back-to-back transitions).
**Alternatives Considered**:
- OSVVM: Similar to UVVM but less widely adopted in space-grade projects.
- SystemVerilog Assertions (SVA): Not supported by all VHDL tools (PSL is more portable).

### 7. SDC Constraints: NXmap-Specific
**Decision**: Use `set_max_delay -datapath_only` for CDC paths and `set_false_path` for reset trees.
**Reasoning**:
- NanoXplore NXmap requires explicit CDC constraints to avoid timing failures.
- **`set_max_delay`**: Limits delay on async paths (default: 1ns for NG-Medium).
- **`set_false_path`**: Excludes reset trees from timing analysis (they are async by design).
- **`ASYNC_REG`**: Applied to synchronizer FFs to prevent optimization.
**Alternatives Considered**:
- `set_multicycle_path`: Not applicable for async paths.
- No constraints: Risks timing failures in NXmap.

---

## Toolchain Decisions

### 1. Simulation: QuestaSim
**Decision**: Use QuestaSim for RTL simulation and UVVM testbench execution.
**Reasoning**:
- Licensed and available locally.
- Supports PSL assertions and UVVM.
- Industry-standard for space-grade verification.

### 2. Synthesis: NanoXplore NXmap
**Decision**: Use NXmap for synthesis targeting NG-Medium FPGA.
**Reasoning**:
- Vendor toolchain for NanoXplore devices.
- Supports BRAM inference and CDC constraints via SDC.

### 3. Version Control: Local Git
**Decision**: Use local Git repository for all source files.
**Reasoning**:
- Enables tracking of changes and compliance with ECSS documentation requirements.
- Facilitates collaboration and backup.

---

## Coding Guidelines

### 1. Naming Conventions
| Object | Convention | Example |
|--------|------------|---------|
| Signals | `snake_case` | `wr_ptr_gray` |
| Processes | `p_<name>` | `p_write_sync` |
| Generics | `UPPER_CASE` | `DATA_WIDTH` |
| Types | `t_<name>` | `t_fifo_mem` |
| Constants | `C_<NAME>` | `C_FIFO_DEPTH` |

### 2. Process Structure
- **Clocked Processes**: Use `rising_edge(clk)` (no `clk = '1'`).
- **Async Processes**: Only for reset synchronizers (explicitly marked).
- **Combinational Processes**: Use `process(all)` with sensitivity list.

### 3. Attributes
- **Synchronizers**: `attribute ASYNC_REG : string; attribute ASYNC_REG of sync_ff : signal is "true";`
- **BRAM**: Let synthesis infer (no explicit attributes unless required).

### 4. Comments
- **Header**: File description, author, date, ECSS compliance note.
- **In-Line**: Only for non-obvious logic (e.g., Gray-code conversion).
- **Avoid**: Redundant comments (e.g., "increment counter").

---

## Lessons Learned
*To be populated during execution.*
