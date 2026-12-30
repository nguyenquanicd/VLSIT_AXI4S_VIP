# AXI4-Stream · Parameterized source and sink with packet reassembly

## API

Use axi4s_wide_source_if #(DW) with the same byte-aligned width on axi4s_responder_if. Call beat to drive TDATA, TKEEP, TSTRB and routing information independently. Use send_bytes to pack a byte queue, including an empty final beat. Issue individual beats to interleave streams. The sink stores packets by TID and TDEST. For each beat, mask contains low-to-high 32-bit chunks of TKEEP. Side contains TSTRB chunks followed by TUSER.

## Integration limits

Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls.

Use the updated sim/axi4s_vip.f from the repository root with UVM compiled first. Additional standalone interfaces and modules require explicit instantiation. The default UVM agent does not automatically enable them. Run standalone tasks only while their pins have no other active driver. Provide external reset and timeout handling.

## Source map

- [hdl/axi4s_advanced.sv](../hdl/axi4s_advanced.sv)
- [hdl/axi4s_responder_if.sv](../hdl/axi4s_responder_if.sv)
- [hdl/axi4s_if.sv](../hdl/axi4s_if.sv)
- [hdl/axi4s_block.svh](../hdl/axi4s_block.svh)

## Reference and evidence

Design reference — Arm IHI 0051B AXI4-Stream. Development source only. Simulation, conformance, coverage, mutation and independent RTL qualification are NOT_RUN. Never substitute these stimulus utilities for a separately sourced RTL DUT.


## Wide UVM stream source with typed sidebands

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Back-to-back stream transfers and multiword IDs

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## UVM multi-beat streaming with per-beat routing

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Active and passive UVM stream observation

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
