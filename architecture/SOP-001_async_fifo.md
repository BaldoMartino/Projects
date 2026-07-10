# SOP-001: Async FIFO RTL Design (Cummings Architecture)
**Project**: ECSS-Compliant Dual-Clock Asynchronous FIFO
**Version**: 1.0
**Author**: System Pilot (Vibe Code)
**Date**: 2025-07-10
**Compliance**: ECSS-E-ST-20-40C §5.1.4 (CDC), §6.2.2 (BRAM)

---

## 🎯 Objective
Design a **dual-clock asynchronous FIFO** using **Clifford Cummings' architecture** with:
- Gray-code pointers for single-bit transitions.
- 2-stage FF synchronizers for all async crossings.
- Synchronous BRAM inference (NanoXplore NG-Medium).
- Combinational FULL/EMPTY flag generation (zero-latency).

---

## 📥 Inputs
| Input | Domain | Description |
|-------|--------|-------------|
| `wr_clk` | Write | Write clock (synchronous to write domain) |
| `wr_reset` | Write | Write domain reset (async assertion, sync deassertion) |
| `wr_en` | Write | Write enable (registered) |
| `data_in` | Write | Input data (width = `DATA_WIDTH`) |
| `rd_clk` | Read | Read clock (synchronous to read domain) |
| `rd_reset` | Read | Read domain reset (async assertion, sync deassertion) |
| `rd_en` | Read | Read enable (registered) |

---

## 📤 Outputs
| Output | Domain | Description |
|--------|--------|-------------|
| `full` | Write | FIFO full flag (combinational) |
| `data_out` | Read | Output data (width = `DATA_WIDTH`) |
| `empty` | Read | FIFO empty flag (combinational) |

---

## 🔧 Tool Logic

### 1. Gray-Code Pointer Conversion
**Purpose**: Ensure only **1 bit changes** between consecutive pointers to minimize metastability risk in synchronizers.

#### Binary to Gray Conversion
```vhdl
-- Input: Binary pointer (e.g., wr_ptr_bin)
-- Output: Gray-coded pointer (e.g., wr_ptr_gray)
wr_ptr_gray <= wr_ptr_bin xor (wr_ptr_bin srl 1);
```
**Explanation**:
- Gray code = Binary XOR (Binary >> 1).
- Guarantees **single-bit transitions** for incremental pointers.

#### Gray to Binary Conversion
```vhdl
-- Input: Gray-coded pointer (e.g., rd_ptr_gray_sync)
-- Output: Binary pointer (e.g., rd_ptr_bin_sync)
rd_ptr_bin_sync(0) <= rd_ptr_gray_sync(0);
for i in 1 to ADDR_WIDTH-1 loop
    rd_ptr_bin_sync(i) <= rd_ptr_bin_sync(i-1) xor rd_ptr_gray_sync(i);
end loop;
```
**Explanation**:
- Binary = Gray XOR (Binary >> 1) (recursive).
- Required to reconstruct binary pointers after synchronization.

---

### 2. Pointer Management
**Purpose**: Track read/write positions in the FIFO.

#### Write Pointer (Write Domain)
```vhdl
p_write_ptr: process(wr_clk, wr_reset)
begin
    if wr_reset = '1' then
        wr_ptr_bin <= (others => '0');
    elsif rising_edge(wr_clk) then
        if wr_en = '1' and full = '0' then
            wr_ptr_bin <= std_logic_vector(unsigned(wr_ptr_bin) + 1);
        end if;
    end if;
end process;

-- Convert to Gray code for synchronization
wr_ptr_gray <= wr_ptr_bin xor (wr_ptr_bin srl 1);
```

#### Read Pointer (Read Domain)
```vhdl
p_read_ptr: process(rd_clk, rd_reset)
begin
    if rd_reset = '1' then
        rd_ptr_bin <= (others => '0');
    elsif rising_edge(rd_clk) then
        if rd_en = '1' and empty = '0' then
            rd_ptr_bin <= std_logic_vector(unsigned(rd_ptr_bin) + 1);
        end if;
    end if;
end process;

-- Convert to Gray code for synchronization
rd_ptr_gray <= rd_ptr_bin xor (rd_ptr_bin srl 1);
```

---

### 3. Synchronizer Chains
**Purpose**: Safely cross clock domains for pointers and flags.

#### Write Pointer to Read Domain
```vhdl
-- Stage 1: Synchronize Gray-coded write pointer to read clock
p_wr_ptr_sync_stage1: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        wr_ptr_gray_sync1 <= wr_ptr_gray;
    end if;
end process;

-- Stage 2: Second synchronization stage
p_wr_ptr_sync_stage2: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        wr_ptr_gray_sync2 <= wr_ptr_gray_sync1;
    end if;
end process;

-- Apply ASYNC_REG attribute to prevent synthesis optimization
attribute ASYNC_REG : string;
attribute ASYNC_REG of wr_ptr_gray_sync1 : signal is "true";
attribute ASYNC_REG of wr_ptr_gray_sync2 : signal is "true";

-- Use synchronized pointer for FULL/EMPTY calculation
wr_ptr_gray_sync <= wr_ptr_gray_sync2;
```

#### Read Pointer to Write Domain
```vhdl
-- Stage 1: Synchronize Gray-coded read pointer to write clock
p_rd_ptr_sync_stage1: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        rd_ptr_gray_sync1 <= rd_ptr_gray;
    end if;
end process;

-- Stage 2: Second synchronization stage
p_rd_ptr_sync_stage2: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        rd_ptr_gray_sync2 <= rd_ptr_gray_sync1;
    end if;
end process;

-- Apply ASYNC_REG attribute
attribute ASYNC_REG : string;
attribute ASYNC_REG of rd_ptr_gray_sync1 : signal is "true";
attribute ASYNC_REG of rd_ptr_gray_sync2 : signal is "true";

-- Use synchronized pointer for FULL/EMPTY calculation
rd_ptr_gray_sync <= rd_ptr_gray_sync2;
```

---

### 4. FULL/EMPTY Flag Generation
**Purpose**: Combinational logic to determine FIFO state with **zero latency**.

#### FULL Flag (Write Domain)
```vhdl
-- FULL when write pointer catches up to read pointer (circular buffer)
-- Gray-code comparison: wr_ptr_gray = {~rd_ptr_gray_sync(ADDR_WIDTH-1:1), rd_ptr_gray_sync(0)}
full <= '1' when wr_ptr_gray = (not rd_ptr_gray_sync(ADDR_WIDTH-1 downto 1) & rd_ptr_gray_sync(0)) else '0';
```
**Explanation**:
- In a circular buffer, FULL occurs when the write pointer is **1 position behind** the read pointer.
- Gray-code comparison accounts for wrap-around.

#### EMPTY Flag (Read Domain)
```vhdl
-- EMPTY when read pointer catches up to write pointer
empty <= '1' when rd_ptr_gray = wr_ptr_gray_sync else '0';
```
**Explanation**:
- EMPTY occurs when read and write pointers are equal.

---

### 5. BRAM Inference
**Purpose**: Ensure synchronous BRAM inference on NanoXplore NG-Medium.

#### Memory Declaration
```vhdl
-- Synchronous BRAM array (inferred by NXmap)
type t_fifo_mem is array (0 to (2**ADDR_WIDTH - 1)) of std_logic_vector(DATA_WIDTH-1 downto 0);
signal fifo_mem : t_fifo_mem := (others => (others => '0'));
```

#### Write Port (Write Domain)
```vhdl
p_write_bram: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        if wr_en = '1' and full = '0' then
            fifo_mem(to_integer(unsigned(wr_ptr_bin))) <= data_in;
        end if;
    end if;
end process;
```
**Key Points**:
- **Synchronous write**: Only on `rising_edge(wr_clk)`.
- **Registered address**: `wr_ptr_bin` is registered in the write domain.

#### Read Port (Read Domain)
```vhdl
p_read_bram: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        if rd_en = '1' and empty = '0' then
            data_out <= fifo_mem(to_integer(unsigned(rd_ptr_bin)));
        end if;
    end if;
end process;
```
**Key Points**:
- **Synchronous read**: Only on `rising_edge(rd_clk)`.
- **Registered address**: `rd_ptr_bin` is registered in the read domain.
- **No async reads**: Guarantees BRAM inference.

---

## ⚠️ Edge Cases

| Case | Behavior | Handling |
|------|----------|----------|
| Write when FULL | Ignore `wr_en` | `full` flag prevents write |
| Read when EMPTY | Ignore `rd_en` | `empty` flag prevents read |
| Simultaneous read/write | Valid | Independent clock domains |
| Reset during operation | Clear pointers | Async assertion, sync deassertion |
| Clock domain skew | Handled | Synchronizers ensure stability |

---

## 🔍 Verification Checklist
- [ ] Gray-code pointers transition with **single-bit changes**.
- [ ] Synchronizers are **2-stage** with `ASYNC_REG` attributes.
- [ ] FULL/EMPTY flags are **combinational** (zero-latency).
- [ ] BRAM accesses are **synchronous** (no async reads/writes).
- [ ] All async crossings pass through synchronizers.
- [ ] No combinational loops or latch inference.

---

## 📝 Revision History
| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2025-07-10 | System Pilot | Initial release |
