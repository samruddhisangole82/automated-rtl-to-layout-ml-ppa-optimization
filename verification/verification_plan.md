# RTL verification plan

[Project](../README.md) · [Bench matrix](../docs/designs.md#functional-checks) · [Regression driver](run.py)

Run `python verification/run.py --waves` from the root with Icarus Verilog 12 and `vvp` installed. The driver elaborates the 32 sources together and runs 16 simulations. Each requires a zero exit status and a PASS marker. The 60-second timeout applies to each simulator process. The regression exercises ten RTL tops. It does not measure code coverage or certify protocol compliance.

## Synchronous FIFO architecture

```mermaid
flowchart LR
    W[Write enable] --> PUSH{Space available?}
    PUSH -->|Yes| WP[Write pointer]
    DIN[Data in] --> RAM[Storage array]
    WP -->|Address| RAM
    R[Read enable] --> POP{Data available?}
    POP -->|Yes| RP[Read pointer]
    RP -->|Address| RAM
    RAM -->|Accepted read| Q[Registered data out]
    PUSH -->|Push| COUNT[Occupancy counter]
    POP -->|Pop| COUNT
    COUNT -->|Full| PUSH
    COUNT -->|Empty| POP
```

The [FIFO](../rtl/fifo.v) advances a pointer on each accepted transfer and explicitly wraps at depth minus one. At depth five a three-bit address can represent illegal locations 5, 6 and 7. The test also uses depth 16 to exercise a power-of-two boundary.

## Scoreboard

```mermaid
flowchart LR
    S[Directed and seeded stimulus] -->|Falling edge| DUT[FIFO RTL]
    S -->|Same inputs| REF[Queue model]
    DUT -->|Data and flags| C{Compare after edge}
    REF -->|Expected head and occupancy| C
    C -->|Mismatch| F[Stop with diagnostics]
    C -->|Match| N[Next operation]
```

The [testbench](tb_fifo.sv) derives acceptance from its own queue occupancy before the rising edge. It compares data, full and empty one nanosecond later. Both requests may be asserted together. At full occupancy only a read succeeds. At empty occupancy only a write succeeds. In between, both transfers succeed and the count holds.

![FIFO trace showing full, blocked write and concurrent operations](../docs/figures/fifo_waveform.png)

At 85 ns the first read returns zero, equal to the reset output. The falling full flag and model count distinguish it from a blocked read. At 95 ns the output changes to one and the queue accepts 42. The plotted count belongs to the testbench reference model. The bench compares flags with this model on every step, including 512 seeded random transactions and the final drain.

## Counter behavior

![Icarus trace of a stall followed by a mixed-radix carry](../docs/figures/counters_waveform.png)

At 165 ns enable is low and both counters hold hexadecimal 0E. At 175 ns the binary counter advances to 0F. The other counter clears its low digit and increments the upper word to produce 10. The [bench](tb_counters.sv) counts enabled cycles independently. For N cycles it expects N and 16 × floor(N / 15) + N mod 15, respectively. A later reset with enable high tests reset priority.

## Arbitration

The [arbiter](../rtl/arbiter.v) chooses the highest programmed priority and gives a tie to the lowest requesting ID. The [encoder](../rtl/priority_encoder.v) independently returns the highest asserted index. For requests 0 and 3 at equal priority, expect grant 0 and encoder index 3. Disabling arbitration must clear the grant while leaving the encoder independent.

The [bench](tb_arbitration.sv) checks the winning request against every competitor. Four requesters with two priority bits give 16 masks × 256 assignments × 2 enable values = 8,192 checks. With eight requesters it uses all 256 masks, four priority patterns and both enable values for another 2,048 checks.

## Other checks and exclusions

The [complete matrix](../docs/designs.md#functional-checks) covers arithmetic, multiplier completion and error injection. The Hamming bench performs correction in the reference logic. The historical [asynchronous FIFO](../rtl/async_fifo.v) has unsynchronized binary pointers and is excluded from the functional regression. Timing constraint repairs do not resolve that clock-domain crossing.

The Icarus traces under `build/` are digital functional simulations with a 10 ns stimulus period. The [Xcelium activity bench](../flow/genus/activity_tb.sv) uses the selected synthesis period. See [plot regeneration](../docs/reproduce.md#offline-checks) to redraw both traces.
