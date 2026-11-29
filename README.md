# Asynchronous FIFO (Gray-Code Pointers) in Verilog

A synthesizable, parameterizable **asynchronous (dual-clock) FIFO** written in Verilog RTL. It safely moves data between two completely independent clock domains using **Gray-coded pointers** and **two-flip-flop synchronizers**. The repository contains the RTL and a self-checking testbench.

![Verilog](https://img.shields.io/badge/Language-Verilog-blue)
![Type](https://img.shields.io/badge/Design-CDC%20%2F%20Async%20FIFO-orange)

---

## Table of Contents

1. [Features](#features)
2. [Architecture](#architecture)
3. [Repository Structure](#repository-structure)
4. [RTL Modules](#rtl-modules)
5. [Parameters and Ports](#parameters-and-ports)
6. [How It Works](#how-it-works)
7. [Testbench](#testbench)
8. [Design Notes and Limitations](#design-notes-and-limitations)
9. [Future Work](#future-work)
10. [License](#license)

---

## Features

- Independent write and read clocks (no frequency or phase relationship required)
- Gray-code pointer synchronization across clock domains
- Two-flip-flop synchronizers in both directions (read to write, write to read)
- Registered `wfull` and `rempty` flags, generated from the *next* pointer values
- Active-low asynchronous reset in each domain
- Parameterizable data width and depth
- Self-checking testbench covering full, empty, overflow and underflow scenarios

Default configuration:

| Parameter | Value |
|---|---|
| Data width | 8 bits |
| FIFO depth | 8 words |
| Address width | 3 bits |
| Pointer width | 4 bits (`ADDR_WIDTH + 1`) |
| Write clock (testbench) | 100 MHz (10 ns) |
| Read clock (testbench) | ~66.67 MHz (15 ns) |

---

## Block Diagram
<img width="1036" height="572" alt="Screenshot 2026-11-29 111350" src="https://github.com/user-attachments/assets/d67901d0-fb28-401d-99c0-a2a7284aa9b6" />



## Architecture

```
  WRITE DOMAIN (wclk)                          READ DOMAIN (rclk)
  -------------------                          ------------------

  winc, wdata                                          rinc
      |                                                  |
      v                                                  v
 +--------------+                                +--------------+
 | wptr_handler |                                | rptr_handler |
 | wbin, wgray  |                                | rbin, rgray  |
 | FULL logic   |                                | EMPTY logic  |
 +--------------+                                +--------------+
   |         |  wbin[2:0]                  rbin[2:0] |         |
 wfull       +-------------+          +--------------+      rempty
                           v          v
                      +----------------------+
                      |       fifo_mem       |----> rdata
                      +----------------------+

 rgray_sync <---[ sync_r2w ]<------------------- rgray
 (to wptr_handler)                (read pointer sent to write domain)

 wgray ------------------------------>[ sync_w2r ]---> wgray_sync
 (write pointer sent to read domain)               (to rptr_handler)
```

The write pointer lives entirely in the `wclk` domain and the read pointer entirely in the `rclk` domain. Only the **Gray-coded** pointers cross the boundary, each through a 2-FF synchronizer.

---

## Repository Structure

```
async-fifo/
|-- rtl/
|   |-- synchronizer.v      # 2-FF synchronizer
|   |-- wptr_handler.v      # Write pointer + FULL flag
|   |-- rptr_handler.v      # Read pointer + EMPTY flag
|   |-- fifo_mem.v          # Register-array memory
|   `-- async_fifo.v        # Top-level wrapper
|-- TEST_BENCH/
|   `-- tb_async_fifo.v     # Self-checking testbench
`-- README.md
```

---

## RTL Modules

| Module | File | Purpose |
|---|---|---|
| `synchronizer` | `synchronizer.v` | Two back-to-back flip-flops clocked by the destination clock; reduces metastability probability |
| `wptr_handler` | `wptr_handler.v` | Maintains binary (`wbin`) and Gray (`wgray`) write pointers; generates `wfull` |
| `rptr_handler` | `rptr_handler.v` | Maintains binary (`rbin`) and Gray (`rgray`) read pointers; generates `rempty` |
| `fifo_mem` | `fifo_mem.v` | `DEPTH x DATA_WIDTH` register array; synchronous write, combinational read |
| `async_fifo` | `async_fifo.v` | Top level; instantiates and wires everything together |

---

## Parameters and Ports

### Top-level parameters (`async_fifo`)

| Parameter | Default | Description |
|---|---|---|
| `DATA_WIDTH` | 8 | Width of each data word |
| `ADDR_WIDTH` | 3 | log2 of FIFO depth (depth = `2^ADDR_WIDTH`) |

`PTR_WIDTH` is derived internally as `ADDR_WIDTH + 1`.

### Top-level ports

| Port | Dir | Domain | Description |
|---|---|---|---|
| `wclk` | in | write | Write clock |
| `wrst_n` | in | write | Active-low async reset |
| `winc` | in | write | Write request |
| `wdata[DATA_WIDTH-1:0]` | in | write | Write data |
| `wfull` | out | write | FIFO full flag |
| `rclk` | in | read | Read clock |
| `rrst_n` | in | read | Active-low async reset |
| `rinc` | in | read | Read request |
| `rdata[DATA_WIDTH-1:0]` | out | read | Read data |
| `rempty` | out | read | FIFO empty flag |

---

## How It Works

### 1. Binary and Gray pointers
- The **binary pointer** is convenient for incrementing and for addressing memory.
- The **Gray pointer** (`gray = (bin >> 1) ^ bin`) changes only **one bit** per increment, so it is safe to sample from another clock domain even if the sampling edge lands on a transition.

Synchronizing a multi-bit binary pointer directly is unsafe: for example `0111 -> 1000` flips four bits at once, and the destination domain could capture an invalid intermediate value.

### 2. Extra pointer bit
The memory has `2^ADDR_WIDTH` locations, but pointers are `ADDR_WIDTH + 1` bits wide. The extra MSB tracks wrap-around so the FIFO can distinguish **full** from **empty** when both pointers point to the same address.

```
waddr = wbin[ADDR_WIDTH-1:0]
raddr = rbin[ADDR_WIDTH-1:0]
```

### 3. EMPTY detection (read domain)
The FIFO is empty when the next read Gray pointer equals the synchronized write Gray pointer:

```verilog
rempty_next = (rgray_next == wptr_sync);
```

### 4. FULL detection (write domain)
The FIFO is full when the next write Gray pointer equals the synchronized read Gray pointer with the **top two bits inverted**:

```verilog
wfull_next = (wgray_next == {~rptr_sync[PTR_WIDTH-1:PTR_WIDTH-2],
                              rptr_sync[PTR_WIDTH-3:0]});
```

### 5. Conservative flags
Because each domain sees the other's pointer only after two synchronizer stages, the flags are **conservative**:
- `wfull` may stay asserted briefly after a read frees space.
- `rempty` may stay asserted briefly after a write adds data.

This is intentional and guarantees no overflow or underflow.

### 6. Write and read operations
- **Write:** accepted when `winc && !wfull` on `posedge wclk`; data is stored at `waddr` and the pointer increments.
- **Read:** accepted when `rinc && !rempty` on `posedge rclk`; `rdata` shows `mem[raddr]` and the pointer increments.

---

## Testbench

`tb/tb_async_fifo.v` drives two unrelated clocks (10 ns and 15 ns periods) and exercises this sequence:

1. Assert and release reset in both domains.
2. Write 8 words (`0x10` to `0x17`) and check that `wfull` asserts.
3. Attempt a 9th write (`0xFF`); it must be rejected.
4. Read 8 words, comparing each against the expected value.
5. Check that `rempty` asserts.
6. Attempt an extra read; the read pointer must not advance.

Stimulus is driven on the falling clock edge to avoid testbench/DUT race conditions. Mismatches are reported with an `ERROR: Expected ..., Received ...` message.

> Simulation instructions and results will be added in a later update.

---

## Design Notes and Limitations

- `ADDR_WIDTH >= 2` is required, because the full comparison uses `PTR_WIDTH-3:0`.
- The memory read is **combinational** (asynchronous). To infer FPGA **block RAM**, convert it to a synchronous-read memory.
- Reset *assertion* is asynchronous, but in real hardware reset *deassertion* should be synchronized separately in each clock domain.
- For FPGA/ASIC implementation, apply proper **CDC constraints** and make sure the synchronizer flops are recognized and kept close together.
- The testbench is directed rather than random, so it is not exhaustive.

---

## Future Work

- Simulation scripts, waveforms and results
- Randomized, independent clock frequencies and phases
- Random write/read request generation with a scoreboard
- SystemVerilog assertions for overflow and underflow
- Almost-full / almost-empty flags
- Synchronous-read (BRAM-friendly) memory option
- Per-domain reset synchronizers

---

## License

This project is released under the MIT License. See `LICENSE` for details.

---

## Author

AKASH SINGH ANAND
Akash2402007
