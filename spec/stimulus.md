# AXI4S stimulus and coverage

Use source mode for block and error sequences. Use axi4s_capture_seq with sink_mode enabled. Low mask nibble carries KEEP and high nibble carries STRB. Destination, ID and USER are fixed for this packet. Use the stream profile for per-beat changes.

The active agent supplies cfg to its sequencer. Use the block sequence for combinations or a named variant for a fixed constraint. The sequence randomizes at start if the caller has not randomized it. Each start consumes one configuration. Read last_item after completion. A window holds the sequencer until all slots complete or the watchdog aborts it. Set max_cycles for the entire request. Span counts decoded words.

The opt-in axi4s_error_seq drives ILLEGAL_STROBE for one sample and restores idle. Its exp_chk_id names axi4s_chk_pkg::FAULT_ID. Use a four-state simulator for X injection. A peer can accept an invalid transfer or remain stalled. Isolate negative traffic and reset the peer before resuming normal operation. An expected ID does not suppress or confirm the assertion.

## Sequence classes

- axi4s_block_seq
- axi4s_packet_seq
- axi4s_single_seq
- axi4s_continuous_seq
- axi4s_sparse_seq
- axi4s_position_seq
- axi4s_capture_seq
- axi4s_error_seq

## Example inside a UVM task

```systemverilog
axi4s_block_seq s = new();
if (!s.randomize() with { count == 1; }) $fatal;
s.start(agent.sequencer);
```

## Coverage

With en_cov enabled the monitor supplies the subscriber independently of external listeners. COV-AXI4S-OUTCOME samples malformed and reset-aborted records. COV-AXI4S-MODES excludes those records and crosses id with span and each remaining field individually.

Observed fields include id, dest. These are coverage definitions. No coverage percentage or compliance result is available.

## Source files

- [hdl/axi4s_checker.sv](../hdl/axi4s_checker.sv)
- [hdl/axi4s_chk_pkg.sv](../hdl/axi4s_chk_pkg.sv)
- [uvm/axi4s_agent.svh](../uvm/axi4s_agent.svh)
- [uvm/axi4s_coverage.svh](../uvm/axi4s_coverage.svh)
- [uvm/axi4s_driver.svh](../uvm/axi4s_driver.svh)
- [uvm/axi4s_item.svh](../uvm/axi4s_item.svh)
- [uvm/axi4s_monitor.svh](../uvm/axi4s_monitor.svh)
- [uvm/axi4s_vip_pkg.sv](../uvm/axi4s_vip_pkg.sv)
- [uvm/seq/axi4s_library.svh](../uvm/seq/axi4s_library.svh)


## Sequenced operations

See [multi-step UVM operations](services.md) for command fields and an example.
