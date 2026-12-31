# AXI4S sequenced operations

Source mode only. Sidebands pack ID, DEST, USER, STRB and KEEP from most to least significant. Each ID and DEST pair must close with LAST. Optional p_gaps counts idle ticks before each beat.

## Example inside a UVM task

```systemverilog
axi4s_routed_packet_seq s = new();
s.command.p_data='{1,2,3};
s.command.p_sidebands='{32'h010200ff,32'h020300ff,32'h010200ff};
s.command.p_last_flags='{0,1,1};
s.start(agent.sequencer);
```

[Service commands](../uvm/axi4s_services.svh)

| Sequence | Inputs | In/out | Outputs |
|---|---|---|---|
| axi4s_routed_packet_seq | p_data, p_sidebands, p_last_flags, p_gaps | — | p_status |

## Dependent operations

Queue distinct axi4s_item instances or the corresponding command classes (replace the final _seq with _cmd) in axi4s_chain_seq.requests. The sequence locks the sequencer, clones each request and stores the completed copy in results. Override prepare_step to consume earlier results before sending the next request. first_error is zero based and defaults to −1. Set stop_on_error to zero to continue after a device error. Reset or watchdog abort always stops the chain.

Each service uses the existing active driver's hooks and watchdog. Configure all arguments explicitly. Use command.completion and command.status first. Output and in/out arguments may be stale after cancellation. Inspect protocol fields for device outcomes. Sequencer ownership does not imply a continuous chip select or a bus lock.


Runtime qualification remains deferred.


## Stream width conversion

See [byte ordering, USER layout and partial transfers](width_adapter.md).

## Switch configuration

See [compact ID mapping and independent output scheduling](switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Parameterized pin checks

Added 3 optional [pin assertions and trigger covers](wide_checks.md) for axi4s_wide_source_if. Runtime verification is deferred.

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
