# AXI4-Stream · Back-to-back stream transfers and multiword IDs

## Usage

Use positive IW and TW on both sides. Read id_words and dest_words as low-first 32-bit chunks. The existing id and address remain low-order views. Stream reassembly indexes the complete ID and destination pair. Set continuous_ready before serve for uninterrupted reception without delay replies. send_stream takes stream_beat_t entries, including per-beat TLAST and user fields, and returns the accepted beat count.

## Integration

Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls.

Use sim/axi4s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/axi4s_advanced.sv](../hdl/axi4s_advanced.sv)
- [hdl/axi4s_responder_if.sv](../hdl/axi4s_responder_if.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — AMBA AXI4-Stream. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## UVM multi-beat streaming with per-beat routing

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Active and passive UVM stream observation

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
