# AXI4-Stream conversion for receivers without position-byte support

Set `POSITION_AS_DATA=1` on `axi4s_width_adapter`, `axi4s_async_width_adapter` or the offline `width_converter` when the receiving endpoint cannot consume position bytes. Set `POSITION_FILL` to the replacement byte, which defaults to 00h. A kept byte with TSTRB low becomes a data byte with TSTRB high at its existing position. The output retains the ordering of all kept lanes, their USER fields and their packet boundaries. The width adapter's normal handling of null lanes still applies.

For a switch, set `POSITION_AS_DATA_PORTS` only for the destinations that need conversion. The `PORT_POSITION_FILL` array selects the replacement byte for each output. Conversion occurs on the copy loaded into the selected output register. In a multicast, destinations that support position bytes still receive the original qualifiers. The output register holds the chosen representation through backpressure.

For example, `TKEEP=4'b1011` and `TSTRB=4'b1001` mark lane 1 as a position byte and lane 2 as a null byte. On a selected switch output, the result is `TKEEP=4'b1011` and `TSTRB=4'b1011`, with the fill value in lane 1. A receiver with no TSTRB input can use this representation. If it also lacks TKEEP, enable [full-width output](no_keep_output.md) on a width adapter to compact null lanes and enforce complete transfers. This conversion writes a byte value in place of the original position marker, so use a fill agreed by the endpoints when adapting a partial-update stream.

See [Arm AMBA AXI-Stream §3.2.2](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=36).

Runtime qualification remains NOT_RUN.
