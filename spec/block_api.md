# AXI4-Stream block API

Multi-beat source packets, TKEEP/TSTRB, byte validity, TID/TDEST/TUSER and backpressure, active packet sink with configurable ready delay. Reference profile — Arm IHI 0051B.

Create a axi4s_seq and assign transaction = axi4s_item::type_id::create("request") on that sequence. Set transaction.extended_mode to 1. Fill transaction.words and optional masks using push_back before starting on the active sequencer. Each entry is a 32-bit four-state value. Set the scalar options explicitly as needed. These options are independent of the original single-request fields.

One packet per request. Each masks entry is {TSTRB[3:0],TKEEP[3:0]}, default FF. ID, destination and user remain constant for the packet. Gap counts idle clocks.

| Transaction field | Initial value |
|---|---|
| opt_id | 0 |
| opt_dest | 0 |
| opt_user | 0 |
| opt_gap | 0 |

Status 0 indicates task completion, 1 rejects an invalid option or length, 2 reports a bus or frame error, 3 reports busy or arbitration loss, and 4 reports reset or watchdog expiry. Inspect responses and words after the sequence finishes. A partial result following reset is invalid. Increase cfg.max_cycles for long transfers.

The initial single-role scope is extended below. This is an unqualified source extension. Pin samples are available through monitor.samples. They do not constitute a protocol decoder or compliance evidence.


## Frame capture

Set transaction.capture to 1. It takes priority over extended_mode. Set cfg.sink_mode=1 before build. Use a dedicated sink interface instance. Connect incoming payload and control pins with continuous assignments and leave the external TREADY driver disconnected. Set ready_delay on the interface before capture. Each response packs TID, TDEST, TUSER, TSTRB and TKEEP. TREADY stays low between packets.


## Updated scope

Parameterized sink with interleaved packet reconstruction. Use a dedicated responder interface to collect packets independently per TID/TDEST. Do not activate another sink on the same TREADY.

Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls. See [responder usage](responder.md).


## Extended profile

[Parameterized source and sink with packet reassembly](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Wide UVM stream source with typed sidebands

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Back-to-back stream transfers and multiword IDs

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## UVM multi-beat streaming with per-beat routing

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Active and passive UVM stream observation

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
