# Per-port TUSER widths in the AXI4-Stream switch

Enable `PER_BYTE_USER` and set `INPUT_USER_BITS` and `OUTPUT_USER_BITS` to the bits per byte accepted at each input and expected at each output. `UW` is the physical width of every switch USER vector. Choose `UW` large enough for the widest port's bits per byte multiplied by `DW/8`. The default remains transparent beat USER forwarding.

A port with N USER bits per byte packs all active fields in the low `N*(DW/8)` bits. Lane zero occupies the lowest bits. Connect a narrow external interface to this low slice and tie unused input bits low. Extra output bits are zero. A width of zero models a port without USER. Bits above the configured input fields are ignored.

The switch retains the input metadata until each multicast recipient has taken its copy. For each output, it keeps the common low bits of each byte's USER field, then zero-pads as needed. The operation leaves lane indices, KEEP, STRB, TLAST and stream routing unchanged. An output register retains the converted metadata while that output is stalled. Bypass arbitration and packet locks use the same output conversion as the ordinary FIFO path.

For a 32-bit switch, the following instance accepts two USER bits per byte on its first input and one on its second. The output widths are one and three bits per byte. Each multicast copy adjusts its own USER fields.

```systemverilog
axi4s_switch #(.NS(2), .NM(2), .DW(32), .UW(12), .MULTICAST(1),
               .PER_BYTE_USER(1), .INPUT_USER_BITS('{2,1}),
               .OUTPUT_USER_BITS('{1,3})) fabric (/* AXI-Stream ports */);
```

See [Arm AMBA AXI-Stream §2.9.2](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=31).

Runtime qualification remains NOT_RUN.
