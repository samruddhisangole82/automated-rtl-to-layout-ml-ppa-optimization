# RTL catalog and verification

The synthesis campaign covers 31 blocks. A separate [mixed-radix counter](../rtl/demo_mod_counter.v) brings the repository to 32 RTL tops. The Innovus counts use the 556-row engineering snapshot. The counts below exclude the focused counter demonstration. The Genus column shows timing passes over runs. The Innovus column shows setup, hold and route DRC passes over runs. A dash means the block has no complete four-preset comparison in this snapshot.

[Screen definitions](../results/README.md) · [Run the tests](reproduce.md)

## Datapaths

| Verilog top | Hardware | Genus | Innovus |
| --- | --- | ---: | ---: |
| [adder](../rtl/adder.v) | Unsigned sum with carry-in and carry-out | 12/30 | 22/40 |
| [alu](../rtl/alu.v) | Arithmetic, Boolean ops, logical shifts and unsigned compare | 60/100 | 24/40 |
| [barrel_shifter](../rtl/barrel_shifter.v) | Variable left or right logical shift | 32/60 | 10/24 |
| [comparator](../rtl/comparator.v) | Unsigned magnitude and equality flags | 61/100 | 27/36 |
| [multiplier](../rtl/multiplier.v) | Unsigned product | 32/60 | 8/8 |
| [array_multiplier](../rtl/array_multiplier.v) | Shifted partial-product rows | 29/82 | — |
| [booth_multiplier](../rtl/booth_multiplier.v) | Iterative signed Booth datapath with start, busy and done | 84/160 | — |
| [wallace_multiplier](../rtl/wallace_multiplier.v) | 8×8 carry-save tree with a final adder. Wider variants infer multiplication | 74/163 | — |
| [mac](../rtl/mac.v) | Single-stage product accumulation | 39/100 | 12/16 |
| [pipelined_mac](../rtl/pipelined_mac.v) | Registered product feeding an enabled accumulator | 34/70 | — |
| [fir_filter](../rtl/fir_filter.v) | Signed tapped delay line and fixed-width sample sum | 28/100 | — |

## Storage and control

| Verilog top | Hardware | Genus | Innovus |
| --- | --- | ---: | ---: |
| [counter32](../rtl/counter32.v) | 32-bit binary up-counter with enable | 69/74 | 39/40 |
| [fifo](../rtl/fifo.v) | Single-clock queue with occupancy count and explicit pointer wrap | 17/29 | 20/28 |
| [async_fifo](../rtl/async_fifo.v) | Two clocks and binary pointers. See the CDC caveat below | 68/93 | 16/40 |
| [register_file](../rtl/register_file.v) | One write port and two read ports | 62/100 | 8/12 |
| [cache_controller](../rtl/cache_controller.v) | Request and response logic with parameterized line storage | 66/100 | 16/20 |
| [sdram_controller](../rtl/sdram_controller.v) | Read, write and refresh control state machine | 75/99 | 25/32 |
| [dma_controller](../rtl/dma_controller.v) | Address and length tracking for transfers | 75/97 | 27/36 |
| [watchdog_timer](../rtl/watchdog_timer.v) | Kick and timeout counter | 69/96 | — |

## Interconnect and arbitration

| Verilog top | Hardware | Genus | Innovus |
| --- | --- | ---: | ---: |
| [arbiter](../rtl/arbiter.v) | Programmable priorities and a valid grant ID | 23/100 | — |
| [priority_encoder](../rtl/priority_encoder.v) | Highest asserted request index | 73/100 | 26/36 |
| [cascaded_priority](../rtl/cascaded_priority.v) | Grouped priority selection and one-hot grant | 81/194 | — |
| [crossbar](../rtl/crossbar.v) | Four-way data selection | 82/100 | 23/32 |
| [parameterized_crossbar](../rtl/parameterized_crossbar.v) | Packed data and select buses with generated output multiplexers | 77/100 | — |
| [packet_router](../rtl/packet_router.v) | Four inputs with valid bits and destination selection | 71/98 | 16/28 |
| [axi_lite_slave](../rtl/axi_lite_slave.v) | Register access with independent address and data channels | 64/94 | 20/20 |

## Serial interfaces and coding

| Verilog top | Hardware | Genus | Innovus |
| --- | --- | ---: | ---: |
| [uart_tx](../rtl/uart_tx.v) | Baud divider and transmit state machine | 60/99 | 23/24 |
| [i2c_master](../rtl/i2c_master.v) | Clock divider, data direction and serial transfer control | 55/100 | 13/16 |
| [spi_master](../rtl/spi_master.v) | Serial clock, chip select and shift registers | 71/99 | 21/28 |
| [crc_generator](../rtl/crc_generator.v) | Parameterized polynomial feedback with data-valid gating | 123/190 | — |
| [hamming_encoder](../rtl/hamming_encoder.v) | Parity insertion at power-of-two bit positions | 144/197 | — |

## Functional checks

[The runner](../verification/run.py) elaborates the source set and runs seven self-checking benches in 16 configurations. The Booth, Wallace and Hamming benches come from the original width sweeps. The counter, datapath, arbitration and synchronous FIFO benches extend the regression for this repository.

| Bench | Configurations | What it checks |
| --- | ---: | --- |
| [Counters](../verification/tb_counters.sv) | 1 | Reset priority, enable stalls and carries across the low digit against an independent cycle count |
| [Datapath](../verification/tb_datapath.sv) | 1 | All 131,072 input combinations of the 8-bit adder, plus ten directed 64-bit ALU checks |
| [Arbitration](../verification/tb_arbitration.sv) | 2 | All masks, both enable states and every priority assignment for 4×2 bits. Four priority patterns for 8×3 bits. Check encoder order and grant tie-breaking |
| [FIFO](../verification/tb_fifo.sv) | 2 | Depths 5 and 16, underflow and overflow attempts, simultaneous access and random operations against a queue model |
| [Booth](../verification/tb_booth_multiplier_param.sv) | 3 | Signed 8-, 16- and 32-bit corners and 32 seeded random operand pairs per width, with a completion timeout |
| [Wallace](../verification/tb_wallace_multiplier_param.sv) | 3 | Five directed and 100 seeded random products at each of 8, 16 and 32 bits |
| [Hamming](../verification/tb_hamming_encoder_param.sv) | 4 | 4-, 8-, 16- and 32-bit data, 34 vectors per width and single-bit flips at every codeword position. The testbench performs correction |

The benches exercise ten RTL tops. Other blocks provide synthesis and physical-design workloads. The protocol examples have no compliance certification.

**CDC caveat.** The historical asynchronous FIFO compares binary pointers across clock domains without synchronizers. Treat it as a synthesis benchmark. The repaired SDC affects timing analysis only. A production implementation would require a CDC-safe architecture, reset handling, constraints and independent CDC verification. The synchronous FIFO regression does not cover the asynchronous block.

## Mixed-radix example

```mermaid
flowchart LR
    E[Enable] --> C{Low digit is 14?}
    C -->|No| A[Increment low digit]
    C -->|Yes| B[Clear low digit and increment upper 28 bits]
    A --> R[32-bit count register]
    B --> R
    R --> C
```

Synchronous reset has priority. When disabled, the register holds its value. For the tested range, after N enabled cycles the expected word is 16 × floor(N / 15) + N mod 15.
