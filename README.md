# RTL to GDSII with OpenLane and SKY130

**CSE224 Digital Design · Yeditepe University**

I implemented five Verilog designs in the SkyWater 130 nm process using OpenLane. The project covers logic synthesis with Yosys, physical design with OpenROAD and layout inspection in KLayout. Each design has its own floorplan, GDSII file and metrics report.

## Implementation results

All five OpenLane runs completed. The reports show **zero Magic DRC violations, zero LVS errors and zero TritonRoute violations** for every design. The antenna checks still report violations. These layouts are course project results, and fabrication readiness remains unverified.

| RTL | Die area (mm²) | Synthesis cells | Antenna nets | Antenna pins | Results |
|:---|---:|---:|---:|---:|:---|
| [alu](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/alu/src/alu.v) | 0.09 | 434 | 24 | 24 | [GDSII](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/alu/final/alu.gds) · [CSV](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/alu/final/metrics.csv) |
| [alu_flags](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/alu_flags/src/alu_flags.v) | 0.1225 | 607 | 27 | 28 | [GDSII](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/alu_flags/final/alu_flags.gds) · [CSV](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/alu_flags/final/metrics.csv) |
| [register_file](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/register_file/src/register_file.v) | 0.49 | 1,073 | 201 | 220 | [GDSII](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/register_file/final/register_file.gds) · [CSV](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/register_file/final/metrics.csv) |
| [half_cpu](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/half_cpu/src/half_cpu.v) | 0.64 | 79 | 32 | 39 | [GDSII](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/half_cpu/final/half_cpu.gds) · [CSV](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/half_cpu/final/metrics.csv) |
| [lab5_full](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/lab5_full/src/lab5_full.v) | 1.44 | 221 | 91 | 110 | [GDSII](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/lab5_full/final/lab5_full.gds) · [CSV](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/lab5_full/final/metrics.csv) |

The area column gives the die boundary set in each floorplan. The five designs occupy separate layouts. The cell column uses `synth_cell_count`. Net and pin counts describe the same antenna check at different levels and should be read separately.

## Design choices

- **ALU variants.** Both 8-bit combinational units support addition, subtraction, multiplication, division and four bitwise operations. The second variant exposes carry, overflow, zero and sign flags. Both return zero for division by zero.
- **Register file.** Sixteen 16-bit registers support two asynchronous reads and one synchronous write. Each address port is 16 bits wide, with the low four bits selecting a register. I set a [25% target placement density](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/register_file/config.json) to leave room for routing.
- **16-bit datapath.** A three-bit program counter steps through eight fixed instructions. A decoder selects two operands, and a register captures the ALU result. The top level ties both memory write enables low.
- **32-bit datapath.** A debounced button advances the program counter. The ALU drives a multiplexed eight-digit hexadecimal display. Both datapaths use fixed examples and have no ALU writeback path to the register file.

## Constraints and verification scope

The [register file](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/register_file/src/register_file.sdc), [16-bit datapath](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/half_cpu/src/half_cpu.sdc) and [32-bit datapath](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/lab5_full/src/lab5_full.sdc) use a 20 ns clock constraint (50 MHz target). Neither standalone ALU has a clock input.

The exported metrics show zero `spef_wns` and `spef_tns`. The SDC files define the clock without external input or output delays. Full setup and hold reports across operating corners and a separate KLayout DRC result would be needed to document broader timing and verification coverage.

### Checks to complete

1. Inspect the reported antenna nets and pins, then repeat the antenna checks after any routing fixes.
2. Verify the shift examples in both datapaths. The instructions select address 1 for the shift amount, and the current RTL initializes that location to zero. The examples therefore exercise a zero-bit shift.
3. Check the power-up behavior of the 32-bit design in the synthesized netlist. Its RTL initializes the program counter and display logic in `initial` blocks.

## Inspect or rerun a design

Open any linked GDSII file in KLayout. To rerun the register file, copy the `register_file` directory into the `designs` directory of an OpenLane installation with the SKY130 PDK. Run this command from the OpenLane root in its configured environment.

```sh
./flow.tcl -design register_file
```

Each design directory contains the RTL, pin order and configuration for its run. Tool and PDK versions can affect the results.

[Project license](https://github.com/EmirKerem/rtl-to-gds-sky130/blob/main/LICENSE) · [OpenLane](https://github.com/The-OpenROAD-Project/OpenLane) · [SkyWater PDK](https://github.com/google/skywater-pdk)
