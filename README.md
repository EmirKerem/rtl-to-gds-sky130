# RTL-to-GDS · SkyWater 130nm

End-to-end ASIC implementation of five digital designs — from a simple ALU to a CPU front-end with 7-segment display — taken from RTL all the way to a tape-out-ready GDSII layout using the open-source [OpenLane](https://github.com/The-OpenROAD-Project/OpenLane) flow and the [SkyWater 130nm PDK](https://github.com/google/skywater-pdk).

CSE224 Digital Design course final project, Yeditepe University.

---

## What's in this repo

Five increasingly complex digital designs, each a complete OpenLane project:

| # | Design | What it does | Die area | Std cells |
|---|--------|-----|---|---|
| 1 | [`alu/`](alu/) | 8-bit combinational ALU, 8 ops (ADD, SUB, MUL, DIV, AND, OR, NOT, XOR) | 0.09 mm² | ~250 |
| 2 | [`alu_flags/`](alu_flags/) | Same ALU + carry / overflow / zero / sign flags | 0.12 mm² | ~550 |
| 3 | [`register_file/`](register_file/) | 16×16-bit register file, 2 read + 1 write port, **16-bit address bus** | 0.49 mm² | ~1100 |
| 4 | [`half_cpu/`](half_cpu/) | Half-CPU: ALU + register-file memory + RF-based instruction memory + decoder + PC | 0.64 mm² | — |
| 5 | [`lab5_full/`](lab5_full/) | Part 4 + button debouncer + 8-digit 7-segment driver | 1.44 mm² | — |

**Total silicon area:** ~2.78 mm² on Sky130.

---

## Signoff status

All five designs pass clean signoff on the typical process corner:

| Check | Tool | alu | alu_flags | register_file | half_cpu | lab5_full |
|---|---|---|---|---|---|---|
| DRC violations | Magic | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ |
| LVS errors | Netgen | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ |
| Setup violations | OpenSTA | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ |
| Hold violations | OpenSTA | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ |
| Max slew / fanout / cap | OpenSTA | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ |
| Antenna violations | OpenROAD | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ | 0 ✅ |
| KLayout vs Magic GDS | XOR | identical ✅ | identical ✅ | identical ✅ | identical ✅ | identical ✅ |

---

## Repository layout

```
.
├── alu/                     # Part 1
│   ├── src/alu.v
│   ├── config.json          # OpenLane configuration
│   ├── pin_order.cfg        # IO pin placement (N/S/E/W)
│   └── final/
│       ├── alu.gds          # Tape-out-ready layout
│       └── metrics.csv      # Synthesis & PnR metrics
├── alu_flags/               # Part 2
├── register_file/           # Part 3
├── half_cpu/                # Part 4
└── lab5_full/               # Part 5
```

Each design folder is self-contained — drop it into `OpenLane/designs/` and run `./flow.tcl -design <name>`.

---

## Quick start

### Prerequisites

- OpenLane 1.0+ (installation guide: <https://openlane.readthedocs.io/>)
- Docker
- KLayout (for layout inspection)
- WSL 2 on Windows, or native Linux

### Reproduce a design

```bash
# From OpenLane root
cp -r /path/to/this/repo/alu designs/
make mount

# Inside the Docker container
./flow.tcl -design alu
```

The flow takes anywhere from 2 minutes (`alu`) to ~25 minutes (`lab5_full`) on a modern laptop. Final GDS lands in:

```
designs/alu/runs/RUN_<timestamp>/results/final/gds/alu.gds
```

### Open the layout in KLayout

```bash
klayout -t SKY130 designs/alu/runs/RUN_*/results/final/gds/alu.gds
```

(Sky130 KLayout technology files are not included here — grab them from the open\_pdks distribution.)

---

## Design details

### Part 1 — ALU (8-bit combinational)

8-bit ALU with 8 operations selected by a 3-bit `op` code:

| op | Operation |
|---|---|
| `000` | `ans = in1 + in2` (ADD) |
| `001` | `ans = in1 - in2` (SUB) |
| `010` | `ans = in1 * in2` (MUL, low 8 bits) |
| `011` | `ans = in1 / in2` (DIV, zero-guarded) |
| `100` | `ans = in1 & in2` (AND) |
| `101` | `ans = in1 \| in2` (OR) |
| `110` | `ans = ~in1` (NOT — unary) |
| `111` | `ans = in1 ^ in2` (XOR) |

Pure combinational, no clock. Yosys synthesizes the division into a multi-cycle restoring divider — the deepest logic path is here, so this is the timing-critical design despite being the smallest.

### Part 2 — ALU with flags

Same operations as Part 1, with four ALU flags:

- **carry** — out-of-range bit for ADD / SUB / MUL
- **overflow** — signed overflow detection for ADD / SUB; set on MUL when the upper 8 bits are non-zero
- **zero** — result is zero
- **sign** — result MSB (negative when interpreted as 2's complement)

Internally uses a 9-bit accumulator for ADD (to capture carry) and a 16-bit accumulator for MUL (so the upper 8 bits drive `carry`/`overflow` correctly).

### Part 3 — Register file

- 16 physical registers, 16-bit values
- **16-bit address bus** as required by the spec — only the lower 4 bits actually index the register array, upper bits are reserved (a true 64K-entry register file is not synthesizable in a standard ASIC flow without a dedicated memory macro)
- 2 asynchronous read ports + 1 synchronous write port
- Write enable (`we`) gates the write

This was the most routing-congested design — solved by lowering `PL_TARGET_DENSITY` to 0.25, enabling `GRT_ALLOW_CONGESTION`, and raising `MAX_FANOUT_CONSTRAINT` to 40.

### Part 4 — Half CPU

Pipeline:

```
PC → IMEM (RF) → Decoder → DMEM (RF) → ALU 16-bit → registered output
```

- 3-bit PC, free-running (naturally wraps 7 → 0)
- **Instruction memory** implemented as an 8×13-bit register file with full `clk` / `we` / `waddr` / `wdata` / `raddr` ports (not a ROM)
- **Data memory** implemented as a 16×16-bit register file (2R + 1W), pre-loaded with `r10 = 10`, `r15 = 15` for self-test
- ALU operations: ADD, SUB, SHL, SHR, AND, OR, NOT, XOR (per Part 4 spec — `mul`/`div` replaced by shifts)
- Instruction format (13-bit):
  - `[12:10]` opcode
  - `[9:6]` src1 address
  - `[5:2]` src2 address
  - `[1:0]` reserved

The 8-entry instruction memory ships with one canonical instruction per opcode, so all eight ALU paths are exercised when the PC sweeps through.

### Part 5 — Full system

Part 4's half-CPU widened to a 32-bit data path, plus FPGA-style peripherals:

- **Button debouncer** — 2-flop synchronizer, 10 ms stability window, single-cycle rising-edge pulse
- **8-digit 7-segment driver** — multiplexed at ~1.5 kHz, displays the 32-bit ALU result in hex
- 32×32-bit data memory, initialized with `r10 = 10`, `r15 = 15`
- PC advances on each debounced button press; 3-bit counter so all 8 instructions are reachable

This is the largest design by area and cell count. The 32-bit data path, two 20-bit counters (debouncer + display refresh), and 32×32 data memory dominate the area.

---

## OpenLane configuration highlights

The interesting knobs I had to tune to get clean signoff across all five designs:

| Parameter | Why I touched it |
|---|---|
| `DIE_AREA` | Sized per design — bigger designs get more room (1200×1200 µm for Part 5) |
| `PL_TARGET_DENSITY` | Lowered to 0.25–0.40 for the larger designs to leave room for routing |
| `GRT_ALLOW_CONGESTION: true` | Lets the global router push congestion to detailed routing on the dense designs (Part 3+) |
| `MAX_FANOUT_CONSTRAINT: 30–40` | Default was too tight for the register files — clock-tree buffers were tripping it |
| `MAX_TRANSITION_CONSTRAINT: 2.0` | Loosened slew limit to accommodate long write-port nets in the register files |
| `CLOCK_PERIOD: 100` (alu_flags) | The combinational ALU has a deep MUL/DIV path; only used as a hint for STA since there's no real clock |
| `FP_PIN_ORDER_CFG` | Custom per-design pin placement so layouts read top-down (inputs west, outputs east, etc.) |

For combinational designs (`alu`, `alu_flags`), `CLOCK_PORT: null` is set so CTS becomes a no-op.

---

## What I learned

A few non-obvious lessons from running this end-to-end:

- **A clean RTL doesn't guarantee a clean GDS.** Setup and DRC pass easily on the small designs, but as soon as you have a register file with two read ports and 16 entries, routing congestion becomes the gating issue — not gate count, not timing.
- **`GRT_ALLOW_CONGESTION: true` is a real trick, not a hack.** OpenROAD's global router is intentionally pessimistic on congestion; letting it pass the problem to detailed routing often works fine.
- **`initial` blocks synthesize.** Yosys translates them into reset values for flops, which means you can preload a memory without an explicit reset state machine. OpenLane is happy with this.
- **Max fanout warnings on clock buffers are usually self-inflicted.** When `MAX_FANOUT_CONSTRAINT` is too tight, CTS hits its own ceiling — raise the limit instead of fighting CTS.
- **The PDK-specific `MAX_FANOUT_CONSTRAINT` in the `scl::sky130_fd_sc_ls` block silently overrides the global one.** Took me a re-run to figure out why bumping the top-level limit wasn't sticking.

---

## Tooling

| Tool | Role |
|---|---|
| **Yosys** | RTL synthesis (Verilog → Sky130 standard cells) |
| **OpenROAD** | Floorplan, placement, CTS, global + detailed routing |
| **Magic** | DRC, parasitic extraction, GDS streaming |
| **Netgen** | LVS |
| **KLayout** | DRC cross-check, GDS streaming, layout inspection |
| **OpenSTA** | Static timing analysis (setup, hold, slew, fanout, cap) |
| **OpenLane** | Glue that orchestrates everything above |

All open-source, all reproducible.

---

## License

MIT for the RTL and configuration files in this repo. The Sky130 PDK is Apache 2.0 (Google / SkyWater); OpenLane is Apache 2.0 (Efabless).

---

## Acknowledgments

- **CSE224 — Digital Design**, Yeditepe University
- The [OpenLane](https://github.com/The-OpenROAD-Project/OpenLane) team at Efabless
- The [SkyWater Open Source PDK](https://github.com/google/skywater-pdk)
- KLayout, Yosys, OpenROAD, Magic, Netgen — the open-source EDA ecosystem
