# AXI4-Stream · Parameterized source and sink with packet reassembly

## API

Use axi4s_wide_source_if #(DW) with the same byte-aligned width on axi4s_responder_if. Call beat to drive TDATA, TKEEP, TSTRB and routing information independently. Use send_bytes to pack a byte queue, including an empty final beat. Issue individual beats to interleave streams. The sink stores packets by TID and TDEST. For each beat, mask contains low-to-high 32-bit chunks of TKEEP. Side contains TSTRB chunks followed by TUSER.

## Integration limits

Use whole data bytes, ID and destination widths 1–32, and positive user width. Existing 32-bit sequences keep their original type.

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
