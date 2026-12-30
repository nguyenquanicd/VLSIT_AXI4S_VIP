# AXI4-Stream · Wide UVM stream source with typed sidebands

## Usage

Create axi4s_profile_pkg::source_agent #(DW,IW,TW,UW). Set vif using a matching virtual axi4s_wide_source_if. Send transfer_item with data, keep, strb, last, id, dest and user. Configure the sink identically. User bits are queued low word first per beat.

## Integration

Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls.

Use sim/axi4s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/axi4s_advanced.sv](../hdl/axi4s_advanced.sv)
- [hdl/axi4s_responder_if.sv](../hdl/axi4s_responder_if.sv)
- [uvm/axi4s_profile_pkg.sv](../uvm/axi4s_profile_pkg.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — AMBA AXI4-Stream. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Back-to-back stream transfers and multiword IDs

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## UVM multi-beat streaming with per-beat routing

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Active and passive UVM stream observation

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
