# AXI4-Stream · Per-stream packet reassembly

## Usage

The base monitor assembles accepted beats per TID and TDEST until TLAST. Each words entry retains physical byte positions. Parallel keep, strobes and users retain sidebands. The typed profile still reports individual beats on observed.

Connect agent.monitor.transfers to a subscriber of axi4s_transfer. The existing samples port continues to publish axi4s_sample on the reference clock. Set cfg.en_monitor_ap to zero to suppress decoded publication. cfg.en_cov controls pin coverage construction and cfg.trace_en enables transaction logging.

The monitor holds an objection while a transfer is open. Its outstanding_ap publishes the current count, and in_reset records sampled reset state. cfg.drain_time_ns adds phase drain time. cfg.decode_limit defaults to 200000 sample clocks and zero disables expiration. Expiration flushes partial records with malformed set. Sampled reset publishes unfinished records with aborted_by_reset set before clearing the decoder.

For serial links choose a reference rate that resolves every protocol transition. Only the fields visible at sampled edges can be reconstructed.

The base driver calls item_done at completion, including cancellation. The completion enum distinguishes OK, ERROR, ABORTED_BY_RESET and TIMEOUT. The existing status is the BFM return code. Subclasses can override pre_drive, post_drive and post_observe. Payload comparison excludes timing, completion and diagnostic metadata. All scalar and queue payload fields retain physical positions. For a list of fields consult do_compare in the item and monitor sources.

Each published object is a new observation. Call clone() before retaining or modifying a received transaction.

## Integration

Set the timeout above the longest packet including interleaved traffic and backpressure.

Use sim/axi4s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/axi4s_advanced.sv](../hdl/axi4s_advanced.sv)
- [uvm/axi4s_agent.svh](../uvm/axi4s_agent.svh)
- [uvm/axi4s_cfg.svh](../uvm/axi4s_cfg.svh)
- [uvm/axi4s_driver.svh](../uvm/axi4s_driver.svh)
- [uvm/axi4s_item.svh](../uvm/axi4s_item.svh)
- [uvm/axi4s_monitor.svh](../uvm/axi4s_monitor.svh)
- [uvm/axi4s_profile_pkg.sv](../uvm/axi4s_profile_pkg.sv)

See [target behavior](peer_modes.md), [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — AMBA AXI4-Stream. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Interleaved packet capture

In sink mode, each capture returns the first completed ID and destination pair. Other partial packets remain buffered across calls. Maintain one sink owner. Reset or driver cancellation discards the partial sink queues. Sidebands remain aligned with words in responses, from ID and DEST through USER, STRB and KEEP. Unknown routes return one beat with status 2. An unknown LAST terminates its context with error. The monitor expires individual streams and reports bad metadata. Stall checks include all sidebands.


## Independent stream clocks

See [FIFO settings, reset propagation and sink observation](width_adapter.md#independent-clocks).

## Wide stream interleaving

See [route scheduling and complete or interrupted packet capture](routes.md).
