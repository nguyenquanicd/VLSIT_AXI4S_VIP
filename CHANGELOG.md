# Unreleased

Added full-width AXI4-Stream output for sinks without TKEEP, with null compaction, trailing TLAST folding and explicit rejection of unrepresentable groups.

Initial unverified initiator and pin monitor preview.

## Unreleased block API

Multi-beat source packets, TKEEP/TSTRB, byte validity, TID/TDEST/TUSER and backpressure. Verification deferred.


## Responder extension

Parameterized stream sink with per-ID/destination interleaved assembly and programmable backpressure. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Parameterized source and sink with packet reassembly. See [integration notes](spec/extensions.md).


## Wide UVM stream source with typed sidebands

See the [profile API and configuration](spec/profiles.md). Runtime qualification is deferred.


## Back-to-back stream transfers and multiword IDs

See the [advanced mode API and configuration](spec/modes.md). Runtime qualification is deferred.


## UVM multi-beat streaming with per-beat routing

See the [combined mode API](spec/combinations.md). Runtime qualification is deferred.


## Active and passive UVM stream observation

See the [peer and monitor API](spec/peer_modes.md). Runtime qualification is deferred.


## Per-stream packet reassembly

See the [decoded transfer API](spec/monitor.md). Clone any published transaction before retaining or modifying it. Runtime qualification is deferred.


## Constrained stimulus and functional coverage

See [sequence classes and monitor coverage](spec/stimulus.md). Runtime qualification remains deferred.


## Sequenced operations

See [multi-step UVM operations](spec/services.md) for command fields and an example.


## Interleaved packet capture

In sink mode, each capture returns the first completed ID and destination pair. Other partial packets remain buffered across calls. Maintain one sink owner. Reset or driver cancellation discards the partial sink queues. Sidebands remain aligned with words in responses, from ID and DEST through USER, STRB and KEEP. Unknown routes return one beat with status 2. An unknown LAST terminates its context with error. The monitor expires individual streams and reports bad metadata. Stall checks include all sidebands.

Runtime qualification remains deferred.


## Per-route backpressure

Set route_delays and clear continuous_ready. The key concatenates TID above TDEST. The target waits for TVALID before selecting the per-beat delay and falls back to next_reply on a miss. For route widths above 64 bits use the interface method directly with the full key. Unknown route or invalid qualifiers report code 2.

See [response policy and reset behavior](spec/responder.md).


## Parameterized UVM integration

DW, IW, TW and UW specialize the sink interface. The typed post_key argument has IW+TW bits. With route_delays enabled, concatenate TID and TDEST without truncation. Use id_words and dest_words for the complete route in observations. The example route is 72 bits. The wide source is in axi4s_profile_pkg.

See [interface types and example](spec/typed_uvm.md).


## Stream width conversion

See [byte ordering, USER layout and partial transfers](spec/width_adapter.md).


## Independent stream clocks

See [FIFO settings, reset propagation and sink observation](spec/width_adapter.md#independent-clocks).

## Wide stream interleaving

See [route scheduling and complete or interrupted packet capture](spec/routes.md).

## Stream switching

See [routing and null transfers](spec/switch.md) for independent output arbitration, multicast delivery, null suppression and empty terminator folding.

## Switch configuration

See [compact ID mapping and independent output scheduling](spec/switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Per-output routing

See [output routing and weighted grants](spec/output_routes.md) for source connectivity, port-specific TID translation and independent multicast weights.

## Parameterized pin checks

Added 3 optional [pin assertions and trigger covers](spec/wide_checks.md) for axi4s_wide_source_if. Runtime verification is deferred.

## Segmented reception

Use [segment delivery and consumer credits](spec/segments.md) to stream long interleaved frames through the pin or UVM responder. Both controls default to zero.

## Byte scheduling

See [Schedule typed streams by byte deficit with packet locking and source gaps](spec/byte_scheduling.md). Runtime qualification remains NOT_RUN.

## Sink windows

See [Capture interleaved AXI stream beats under cyclic sink backpressure](spec/sink_windows.md). Runtime qualification remains NOT_RUN.

## Beat boundaries

See [Preserve source beat boundaries in AXI stream width conversion](spec/beat_boundaries.md). Runtime qualification remains NOT_RUN.

## Per-output packet arbitration

See [Arbitrate AXI stream packets independently on selected switch outputs](spec/packet_arbitration.md). Runtime qualification remains NOT_RUN.

## Per-output FIFO bypass

See [Select AXI stream FIFO bypass separately for each switch output](spec/switch_bypass.md). Runtime qualification remains NOT_RUN.

## Per-path TDEST routing

See [Match and translate stream destinations independently per switch path](spec/switch_destinations.md). Runtime qualification remains NOT_RUN.

## Queued descriptors per stream route

See [Queue multiple AXI stream descriptors on the same route](spec/same_route_queue.md). Runtime qualification remains NOT_RUN.

## Switch routing by TID and TDEST

See [AXI4-Stream switch routing by TID and TDEST](spec/switch_stream_routes.md). Runtime qualification remains NOT_RUN.

## AXI4-Stream TUSER width matching

See [AXI4-Stream TUSER width matching](spec/user_width_matching.md). Runtime qualification remains NOT_RUN.

## AXI4-Stream optional source sideband defaults

See [AXI4-Stream defaults for optional source sidebands](spec/optional_sidebands.md). Runtime qualification remains NOT_RUN.

## AXI4-Stream switch per-port TUSER widths

See [per-port TUSER widths in the AXI4-Stream switch](spec/switch_user_widths.md). Runtime qualification remains NOT_RUN.

## AXI4-Stream metadata-only width conversion

See [AXI4-Stream metadata-only width conversion](spec/metadata_only.md). Runtime qualification remains NOT_RUN.

## AXI4-Stream Continuous_Packets switch profile

See [Continuous_Packets switch profile](spec/continuous_packets.md). Runtime qualification remains NOT_RUN.

## AXI4-Stream position-byte receiver adaptation

See [position-byte receiver adaptation](spec/position_byte_conversion.md). Runtime qualification remains NOT_RUN.
