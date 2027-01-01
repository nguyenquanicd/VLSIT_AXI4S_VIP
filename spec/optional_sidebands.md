# AXI4-Stream defaults for optional source sidebands

Set `INPUT_PRESENT` on `axi4s_width_adapter`, `axi4s_async_width_adapter` or `width_converter`. Its members are `keep`, `strb`, `last`, `id`, `dest` and `user`. They default to one. Set a member to zero for a signal that the source does not drive. Connect VALID and READY normally. The adapter emits the corresponding full set of sidebands for the output.

| Absent signal | Value used before width conversion |
| --- | --- |
| TKEEP | All input byte lanes kept |
| TSTRB | The effective TKEEP |
| TID, TDEST, TUSER | Zero for the absent field |
| TLAST | One on every source transfer by default. Use NO_LAST_PERIOD=0 for constant low or a value greater than one for a periodic packet boundary |

A periodic TLAST counts well-formed accepted source beats independently for each effective TID/TDEST pair, before packing or null beat suppression. For example, with a period of four, the fourth accepted beat for route A terminates route A's packet even if route B interleaves beats. Backpressure does not consume a count. Reset clears partial packet counts and buffered data. Offline UVM conversion starts with empty counts for each call and can stripe multiple routes within a single input item. If TLAST is present, the adapter preserves source packet boundaries and ignores the period setting.

For a source with no byte qualifiers or TLAST and with TID/TDEST routing, use:

```systemverilog
localparam axi4s_packing_pkg::sideband_presence_t SOURCE_PINS =
    '{keep:0, strb:0, last:0, default:1};
axi4s_width_adapter #(.SDW(24), .MDW(40), .INPUT_PRESENT(SOURCE_PINS),
                     .NO_LAST_PERIOD(4)) bridge (/* source and sink ports */);
```

Choose constant-low TLAST only when the downstream path can make progress without packet boundaries. When data width changes, the output can include null padding and still needs TKEEP if the receiver must distinguish those lanes.

For interfaces without a payload, use [metadata-only width conversion](metadata_only.md).

See [Arm AMBA AXI-Stream §3.1](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=34).

Runtime qualification remains NOT_RUN.
