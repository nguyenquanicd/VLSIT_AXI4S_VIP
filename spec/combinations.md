# AXI4-Stream · UVM multi-beat streaming with per-beat routing

## Usage

Populate transfer_item.stream with packed beat_t records. The profile driver sends them in order on consecutive handshakes and holds the active record under stalls. Each record has independent data, keep, strb, id, dest, user and last. Empty streams select the scalar API. Inspect accepted_count after item completion. Enable continuous_ready on the sink for uninterrupted reception.

## Integration

Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls.

Use sim/axi4s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [uvm/axi4s_profile_pkg.sv](../uvm/axi4s_profile_pkg.sv)

See [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — AMBA AXI4-Stream. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Active and passive UVM stream observation

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Wide stream interleaving

See [route scheduling and complete or interrupted packet capture](routes.md).

## Switch configuration

See [compact ID mapping and independent output scheduling](switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Per-output routing

See [output routing and weighted grants](output_routes.md) for source connectivity, port-specific TID translation and independent multicast weights.

## Segmented reception

Use [segment delivery and consumer credits](segments.md) to stream long interleaved frames through the pin or UVM responder. Both controls default to zero.

## Byte scheduling

See [Schedule typed streams by byte deficit with packet locking and source gaps](byte_scheduling.md). Runtime qualification remains NOT_RUN.

## Sink windows

See [Capture interleaved AXI stream beats under cyclic sink backpressure](sink_windows.md). Runtime qualification remains NOT_RUN.

## Beat boundaries

See [Preserve source beat boundaries in AXI stream width conversion](beat_boundaries.md). Runtime qualification remains NOT_RUN.

## Per-output packet arbitration

See [Arbitrate AXI stream packets independently on selected switch outputs](packet_arbitration.md). Runtime qualification remains NOT_RUN.

## Per-output FIFO bypass

See [Select AXI stream FIFO bypass separately for each switch output](switch_bypass.md). Runtime qualification remains NOT_RUN.

## Per-path TDEST routing

See [Match and translate stream destinations independently per switch path](switch_destinations.md). Runtime qualification remains NOT_RUN.

## Queued descriptors per stream route

See [Queue multiple AXI stream descriptors on the same route](same_route_queue.md). Runtime qualification remains NOT_RUN.

## Switch routing by TID and TDEST

See [AXI4-Stream switch routing by TID and TDEST](switch_stream_routes.md). Runtime qualification remains NOT_RUN.
