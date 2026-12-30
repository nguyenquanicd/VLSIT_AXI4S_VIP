# AXI4-Stream width conversion

Use axi4s_width_adapter between two synchronous endpoints or use axi4s_profile_pkg::width_converter to repack a transaction before sending it with a typed driver. Both paths use axi4s_packing_pkg::repacker. The pin adapter is a simulation component with registered outputs. It requires a common clock and active-low reset. It is not an independent RTL reference.

## Byte and route rules

* SDW and MDW are positive multiples of eight. The ratio may be fractional. IW and TW apply to both sides. Bytes leave in increasing lane order within each input beat. A route change or TLAST ends the current group. A partial output is padded with TKEEP and TSTRB deasserted.
* COMPACT defaults to one. It removes individual null lanes and retains position bytes with KEEP set and STRB clear. Set COMPACT to zero to include null lanes in the packed order. A compacted all-null beat is emitted separately, including its TLAST.
* With PER_BYTE zero, U is the beat USER width. Every fragment inherits the original value. Only adjacent beats with identical USER and route can merge. With PER_BYTE one, U is the number of USER bits per lane on each side. Lane zero occupies the least significant U bits. Discarding a null lane also discards its lane metadata.
* CAPACITY counts buffered lane entries in addition to the output register. Reserve at least one complete input beat. s_ready allows room for the worst case. A stalled valid output is held until handshake. A partial group flushes under capacity pressure or after FLUSH_CYCLES available output cycles. Set zero for immediate emission. The offline converter packs greedily, so physical beat boundaries may differ.
* Invalid strobes outside KEEP or unknown route, LAST or qualifiers cause an accepted input to be dropped and latch malformed. Reset clears this flag, pending lanes and the output register. Offline conversion rejects the complete item and returns a null output on invalid input.

## Example with 24-bit input and 40-bit output

The UVM task and pin wiring illustrate separate uses. Supply the clock and reset and start the sink once, directly or through its typed responder. Post response policies for programmable stalls or set continuous_ready.

~~~systemverilog
  import axi4s_profile_pkg::*;
  typedef width_converter #(24,40,8,8,2,1,1) conversion_t;
  task automatic build_stream(output conversion_t::dst_t dst);
    conversion_t::src_t src=new();
    src.stream.push_back({24'h030201,3'b111,3'b101,8'd4,8'd2,6'b111001,1'b0});
    src.stream.push_back({24'h060504,3'b101,3'b101,8'd4,8'd2,6'b100011,1'b1});
    if(!conversion_t::convert(src,dst)) $fatal(1,"Invalid stream");
  endtask
  logic clk,rst_n;
  wire ready,valid,last,accept,malformed;
  wire [39:0] data;
  wire [4:0] keep,strb;
  wire [7:0] id,dest;
  wire [9:0] user;
  axi4s_wide_source_if #(24,8,8,6) src_bus(clk,rst_n,ready);
  axi4s_width_adapter #(.SDW(24),.MDW(40),.U(2),.PER_BYTE(1)) bridge(
    clk,rst_n,src_bus.tvalid,src_bus.tlast,ready,
    src_bus.tdata,src_bus.tkeep,src_bus.tstrb,src_bus.tid,src_bus.tdest,src_bus.tuser,
    valid,last,accept,data,keep,strb,id,dest,user,malformed);
  axi4s_responder_if #(40,8,8,10) sink(clk,rst_n,valid,last,data,keep,strb,id,dest,user,accept);
  initial sink.per_byte_user=1;
~~~

## Sink packet metadata

Set per_byte_user on the sink before receiving a per-byte stream. UW must then be divisible by the sink lane count. Each kept byte in packet.data has a corresponding byte_strobe, byte_beat and byte_lane entry. Beat indices are zero based within the assembled route. Call packet.user_of_byte(index,chunks) to retrieve low-first 32-bit chunks of the associated USER field. Invalid indices return zero. The original mask and side queues preserve physical beat information including empty terminators.

Size the watchdog for source acceptance and account separately for downstream drain. Runtime qualification remains pending.
