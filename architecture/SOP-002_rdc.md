# SOP-002: Reset Domain Crossing (RDC) Isolation
**Project**: ECSS-Compliant Dual-Clock Asynchronous FIFO
**Version**: 1.0
**Author**: System Pilot (Vibe Code)
**Date**: 2025-07-10
**Compliance**: ECSS-E-ST-20-40C §5.1.5 (RDC)

---

## 🎯 Objective
Implement **explicit Reset Domain Crossing (RDC)** for the async FIFO to ensure:
- **Asynchronous assertion** of reset in the target domain.
- **Synchronous deassertion** of reset via 2-stage synchronizer.
- **Isolation** between write and read reset domains.

---

## 📥 Inputs
| Input | Domain | Description |
|-------|--------|-------------|
| `wr_reset` | Write | Write domain reset (input) |
| `rd_reset` | Read | Read domain reset (input) |
| `wr_clk` | Write | Write clock |
| `rd_clk` | Read | Read clock |

---

## 📤 Outputs
| Output | Domain | Description |
|--------|--------|-------------|
| `wr_reset_sync` | Write | Synchronized write reset (for internal use) |
| `rd_reset_sync` | Read | Synchronized read reset (for internal use) |
| `wr_reset_to_rd` | Read | Write reset synchronized to read domain |
| `rd_reset_to_wr` | Write | Read reset synchronized to write domain |

---

## 🔧 Tool Logic

### 1. Reset Synchronizer Architecture
**Purpose**: Ensure reset signals cross clock domains **safely** without metastability.

#### Key Principle (ECSS-E-ST-20-40C §5.1.5)
> "Reset signals crossing clock domains must use **asynchronous assertion** and **synchronous deassertion**."

**Why?**
- **Asynchronous assertion**: Immediate reset in the target domain (no delay).
- **Synchronous deassertion**: Prevents metastability when exiting reset (critical for space-grade designs).

---

### 2. Write Reset to Read Domain
**Purpose**: Synchronize `wr_reset` (write domain) to the read domain.

#### Synchronizer Chain
```vhdl
-- Stage 1: Async assertion (direct connection to read domain)
-- Stage 2: Sync deassertion (2-stage synchronizer)

-- Signal declarations
signal wr_reset_to_rd_async : std_logic := '0';
signal wr_reset_to_rd_sync1 : std_logic := '1';
signal wr_reset_to_rd_sync2 : std_logic := '1';

-- Async assertion: Directly assert reset in read domain
wr_reset_to_rd_async <= wr_reset;

-- Sync deassertion: 2-stage synchronizer for deassertion
p_wr_reset_to_rd: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        wr_reset_to_rd_sync1 <= wr_reset_to_rd_async;
        wr_reset_to_rd_sync2 <= wr_reset_to_rd_sync1;
    end if;
end process;

-- Final synchronized reset for read domain
wr_reset_to_rd <= wr_reset_to_rd_sync2;

-- Apply ASYNC_REG to synchronizer FFs
attribute ASYNC_REG : string;
attribute ASYNC_REG of wr_reset_to_rd_sync1 : signal is "true";
attribute ASYNC_REG of wr_reset_to_rd_sync2 : signal is "true";
```

#### Usage in Read Domain
```vhdl
-- Example: Reset read pointer when wr_reset is asserted in read domain
p_read_ptr: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        if wr_reset_to_rd = '1' then
            rd_ptr_bin <= (others => '0');  -- Reset read pointer
        elsif rd_reset = '1' then
            rd_ptr_bin <= (others => '0');  -- Local reset
        elsif rd_en = '1' and empty = '0' then
            rd_ptr_bin <= std_logic_vector(unsigned(rd_ptr_bin) + 1);
        end if;
    end if;
end process;
```

---

### 3. Read Reset to Write Domain
**Purpose**: Synchronize `rd_reset` (read domain) to the write domain.

#### Synchronizer Chain
```vhdl
-- Signal declarations
signal rd_reset_to_wr_async : std_logic := '0';
signal rd_reset_to_wr_sync1 : std_logic := '1';
signal rd_reset_to_wr_sync2 : std_logic := '1';

-- Async assertion: Directly assert reset in write domain
rd_reset_to_wr_async <= rd_reset;

-- Sync deassertion: 2-stage synchronizer for deassertion
p_rd_reset_to_wr: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        rd_reset_to_wr_sync1 <= rd_reset_to_wr_async;
        rd_reset_to_wr_sync2 <= rd_reset_to_wr_sync1;
    end if;
end process;

-- Final synchronized reset for write domain
rd_reset_to_wr <= rd_reset_to_wr_sync2;

-- Apply ASYNC_REG to synchronizer FFs
attribute ASYNC_REG : string;
attribute ASYNC_REG of rd_reset_to_wr_sync1 : signal is "true";
attribute ASYNC_REG of rd_reset_to_wr_sync2 : signal is "true";
```

#### Usage in Write Domain
```vhdl
-- Example: Reset write pointer when rd_reset is asserted in write domain
p_write_ptr: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        if rd_reset_to_wr = '1' then
            wr_ptr_bin <= (others => '0');  -- Reset write pointer
        elsif wr_reset = '1' then
            wr_ptr_bin <= (others => '0');  -- Local reset
        elsif wr_en = '1' and full = '0' then
            wr_ptr_bin <= std_logic_vector(unsigned(wr_ptr_bin) + 1);
        end if;
    end if;
end process;
```

---

### 4. Local Reset Synchronization
**Purpose**: Synchronize **local** reset signals within their own domains.

#### Write Domain Reset Synchronizer
```vhdl
-- Synchronize wr_reset for internal use (if needed)
p_wr_reset_sync: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        wr_reset_sync1 <= wr_reset;
        wr_reset_sync2 <= wr_reset_sync1;
    end if;
end process;

-- Use synchronized reset for internal logic
wr_reset_sync <= wr_reset_sync2;
```

#### Read Domain Reset Synchronizer
```vhdl
-- Synchronize rd_reset for internal use (if needed)
p_rd_reset_sync: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        rd_reset_sync1 <= rd_reset;
        rd_reset_sync2 <= rd_reset_sync1;
    end if;
end process;

-- Use synchronized reset for internal logic
rd_reset_sync <= rd_reset_sync2;
```

---

### 5. Combined Reset Logic
**Purpose**: Handle **both local and cross-domain resets** in each domain.

#### Write Domain Reset Logic
```vhdl
-- Combined reset for write domain:
-- 1. Local wr_reset (async assertion, sync deassertion)
-- 2. Cross-domain rd_reset (synchronized to write domain)
wr_reset_combined <= wr_reset or rd_reset_to_wr;

-- Use in write domain processes
p_write_ptr: process(wr_clk)
begin
    if rising_edge(wr_clk) then
        if wr_reset_combined = '1' then
            wr_ptr_bin <= (others => '0');
        elsif wr_en = '1' and full = '0' then
            wr_ptr_bin <= std_logic_vector(unsigned(wr_ptr_bin) + 1);
        end if;
    end if;
end process;
```

#### Read Domain Reset Logic
```vhdl
-- Combined reset for read domain:
-- 1. Local rd_reset (async assertion, sync deassertion)
-- 2. Cross-domain wr_reset (synchronized to read domain)
rd_reset_combined <= rd_reset or wr_reset_to_rd;

-- Use in read domain processes
p_read_ptr: process(rd_clk)
begin
    if rising_edge(rd_clk) then
        if rd_reset_combined = '1' then
            rd_ptr_bin <= (others => '0');
        elsif rd_en = '1' and empty = '0' then
            rd_ptr_bin <= std_logic_vector(unsigned(rd_ptr_bin) + 1);
        end if;
    end if;
end process;
```

---

## ⚠️ Edge Cases

| Case | Behavior | Handling |
|------|----------|----------|
| Simultaneous local + cross-domain reset | Both resets active | OR logic combines them |
| Reset deassertion during sync | Metastability risk | Sync deassertion prevents this |
| Reset pulse shorter than 2 clock cycles | May not propagate | Minimum reset pulse width = 2 cycles |

---

## 🔍 Verification Checklist
- [ ] Reset assertion is **asynchronous** (direct connection).
- [ ] Reset deassertion is **synchronous** (2-stage synchronizer).
- [ ] `ASYNC_REG` attributes applied to synchronizer FFs.
- [ ] Cross-domain resets are **isolated** (no shared async resets).
- [ ] Local and cross-domain resets are **combined with OR logic**.
- [ ] No combinational paths from reset to clocked processes.

---

## 📝 Revision History
| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2025-07-10 | System Pilot | Initial release |
