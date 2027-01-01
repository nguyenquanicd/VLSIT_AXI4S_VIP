# AXI4-Stream TUSER width matching

With PER_BYTE set, specify the input bits per byte with `U` and the output bits per byte with `OUTPUT_USER_BITS`. The synchronous adapter, the asynchronous adapter and the offline UVM converter use the same repacker. The output parameter defaults to the input width.

The repacker moves each kept byte and its USER bits together, including position bytes with TSTRB low. It retains the low-order USER bits at each byte position. The high bits of a wider output lane are zero. A narrower output discards the high bits of each input lane. Choose the output width of an adapter for the receivers on that path before trimming. A null lane removed by compaction takes its USER bits with it. Newly padded null lanes have zero USER. The data packing and TID, TDEST and TLAST rules apply independently of the width adjustment.

Zero for `U` omits input USER and treats its one-bit placeholder as ignored. Zero for `OUTPUT_USER_BITS` omits output USER and drives its one-bit placeholder low. With PER_BYTE clear, use equal widths and the existing beat-based VIP policy. A source or sink with absent USER can leave the output placeholder unconnected or tie the input placeholder low.

For example, `axi4s_width_adapter #(.SDW(24),.MDW(40),.PER_BYTE(1),.U(2),.OUTPUT_USER_BITS(3))` takes six input USER bits and produces fifteen output USER bits. The 2-bit value 3 on an input lane becomes 3'b011 in the output lane that carries that byte. With a one-bit output field, it becomes 1'b1.

The `OUTPUT_USER_BITS` parameter follows `PRESERVE_BEATS` in `width_converter`. For example, `width_converter #(24,40,8,8,2,1,1,0,0,0,3)` has a six-bit USER field in its source item and a fifteen-bit USER field in its destination item.

For multiple receivers with different metadata widths, use [switch port TUSER widths](switch_user_widths.md).

See [Arm AMBA AXI-Stream §2.9.2](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=30).

Runtime qualification remains NOT_RUN.
