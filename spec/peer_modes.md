# AXI4-Stream · Active and passive UVM stream observation

## Usage

Subscribe to source_agent.monitor.observed for one transfer_item per accepted beat. The monitor preserves ID, destination, USER, data, strobes, keep and last for each beat including interleaved streams. accepted_count is one per sample. A strobe outside the keep mask sets status. The monitor runs in active and passive agents and never drives ready or valid.

## Integration

Set the matching typed vif for the monitor or use the driver configuration path. Reconstruct packets by ID and destination using last.

Use sim/axi4s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [uvm/axi4s_profile_pkg.sv](../uvm/axi4s_profile_pkg.sv)

See [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — AMBA AXI4-Stream. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Stream width conversion

See [byte ordering, USER layout and partial transfers](width_adapter.md).


## Independent stream clocks

See [FIFO settings, reset propagation and sink observation](width_adapter.md#independent-clocks).

## Wide stream interleaving

See [route scheduling and complete or interrupted packet capture](routes.md).

## Stream switching

See [routing and null transfers](switch.md) for independent output arbitration, multicast delivery, null suppression and empty terminator folding.
