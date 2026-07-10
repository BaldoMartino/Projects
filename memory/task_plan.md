# Task Plan: Dual-Clock Asynchronous FIFO (Cummings Architecture)
**Project**: ECSS-Compliant VHDL RTL + UVVM Verification
**North Star**: Fully synthesizable, RDC-isolated, BRAM-inferred async FIFO with 100% CDC/functional coverage.

---

## Phases & Objectives

### Phase B — Blueprint (Vision and Logic)
- [x] **Discovery**: North Star, Integrations, Source of Truth, Delivery Payload, Behavioral Rules defined.
- [ ] **Data Schema**: Define JSON input/output shape for RTL interfaces (if applicable).
- [ ] **Research**: Review Cummings paper, ECSS-E-ST-20-40C, UVVM docs, NanoXplore NG-Medium constraints.

### Phase L — Link (Connectivity)
- [ ] **Verify**: Confirm QuestaSim license, UVVM library availability, NXmap toolchain access.
- [ ] **Handshake**: Test minimal VHDL compilation in QuestaSim; validate UVVM import.

### Phase A — Architect (3-tier A.N.T.)
#### A — Architecture (/architecture/)
- [ ] **SOP-001**: Async FIFO RTL design (Gray-code pointers, synchronizers, BRAM inference).
- [ ] **SOP-002**: RDC isolation (async assertion, sync deassertion per domain).
- [ ] **SOP-003**: CDC constraints (SDC for NXmap, PSL assertions).
- [ ] **SOP-004**: UVVM testbench architecture (scoreboarding, sequencer).

#### N — Navigation
- [ ] **Router**: Map SOPs to execution scripts (RTL → TB → SDC → Simulation).

#### T — Tools (/execution/)
- [ ] **RTL**: `async_fifo.vhd` (ECSS-compliant, Cummings arch).
- [ ] **Testbench**: `tb_async_fifo.vhd` (UVVM, `p_main` sequencer).
- [ ] **Scripts**: `async_fifo.sdc` (NXmap), `run_questa.do` (QuestaSim).

### Phase S — Stylize (Refinement)
- [ ] **Payload Refinement**: Validate RTL compiles with zero warnings in QuestaSim.
- [ ] **Verify**: Run UVVM testbench; confirm 100% CDC/functional coverage.
- [ ] **Feedback**: Present results for approval.

### Phase T — Trigger (Deployment)
- [ ] **Transfer**: Commit all deliverables to local Git repo.
- [ ] **Automation**: Document triggers (e.g., `make` commands for sim/synth).
- [ ] **Maintenance Log**: Update `CLAUDE.md` with long-term stability notes.

---

## Checklist
- [ ] All SOPs written and reviewed.
- [ ] RTL passes QuestaSim compilation (zero warnings).
- [ ] SDC constraints cover all CDC paths.
- [ ] UVVM testbench achieves 100% coverage.
- [ ] PSL assertions embedded and verified.
- [ ] NXmap synthesis confirms BRAM inference.

---

## Dependencies
- **Blocked by**: None (local tools confirmed available).
- **Risks**: 
  - BRAM inference failure due to async read attempts.
  - CDC violations if synchronizers are misimplemented.
  - UVVM compatibility issues with QuestaSim version.

---

## Notes
- **ECSS-E-ST-20-40C**: Mandatory compliance for all RTL and verification.
- **Cummings Paper**: Reference for Gray-code pointer logic and synchronizer design.
- **NanoXplore NG-Medium**: Target FPGA; BRAM inference must align with vendor guidelines.
