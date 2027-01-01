# AXI4-Stream · axi4s_vip

**Development preview · NOT_RUN · no approved gates**

Multi-beat source packets, TKEEP/TSTRB, byte validity, TID/TDEST/TUSER and backpressure, active packet sink with configurable ready delay. See [current limits](spec/responder.md).

[Draft contract](spec/axi4s_vip_spec.md) · [Interface and transfer task](hdl/axi4s_if.sv) · [Active example](examples/quickstart/axi4s_quickstart.sv) · [Passive example](examples/passive/axi4s_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate axi4s_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/axi4s_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.

## Extended transfers

[Block API, protocol options and limitations](spec/block_api.md) · Development source, verification deferred.


## Frame capture

Set transaction.capture to 1. It takes priority over extended_mode. Set cfg.sink_mode=1 before build. Use a dedicated sink interface instance. Connect incoming payload and control pins with continuous assignments and leave the external TREADY driver disconnected. Set ready_delay on the interface before capture. Each response packs TID, TDEST, TUSER, TSTRB and TKEEP. TREADY stays low between packets.


## Responder extension

Parameterized stream sink with per-ID/destination interleaved assembly and programmable backpressure. [Integration and limitations](spec/responder.md). Verification deferred.


Use a dedicated responder interface to collect packets independently per TID/TDEST. Do not activate another sink on the same TREADY.

**Current limits** — Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls.


## Extended profile

[Parameterized source and sink with packet reassembly](spec/extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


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

## Base pin checks

See the [property inventory](spec/pin_checks.md) for strict_pins configuration, signal assumptions and runtime status.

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
