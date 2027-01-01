# AXI4-Stream width conversion

Use axi4s_width_adapter between two synchronous endpoints or use axi4s_profile_pkg::width_converter to repack a transaction before sending it with a typed driver. Both paths use axi4s_packing_pkg::repacker. For separate clocks use axi4s_async_width_adapter. Both pin adapters are simulation components. Qualification requires an independent RTL reference.

Use [optional source sidebands](optional_sidebands.md) to supply standard defaults and packet framing when wires are absent on the source.

## Byte and route rules

* SDW and MDW are positive multiples of eight. The ratio may be fractional. IW and TW apply to both sides. Bytes leave in increasing lane order within each input beat. A route change or TLAST ends the current group. A partial output is padded with TKEEP and TSTRB deasserted.
* COMPACT defaults to one. It removes individual null lanes and retains position bytes with KEEP set and STRB clear. Set COMPACT to zero to include null lanes in the packed order. By default a compacted all-null beat is emitted separately, including its TLAST.
* With PER_BYTE zero, U is the beat USER width. Every fragment inherits the original value. Only adjacent beats with identical USER and route can merge. With PER_BYTE one, U is the input USER width per lane and OUTPUT_USER_BITS defaults to U. See [TUSER width matching](user_width_matching.md) for unequal or absent widths. Lane zero occupies the least significant U bits. Discarding a null lane also discards its lane metadata.
* CAPACITY counts buffered lane entries in addition to the output register. Reserve at least one complete input beat. s_ready allows room for the worst case. A stalled valid output is held until handshake. A partial group flushes under capacity pressure or after FLUSH_CYCLES available output cycles. Set zero for immediate emission. The offline converter packs greedily, so physical beat boundaries may differ.
* Invalid strobes outside KEEP or unknown route, LAST or qualifiers cause an accepted input to be dropped and latch malformed. Reset clears this flag, pending lanes and the output register. Offline conversion rejects the complete item and returns a null output on invalid input.

Use [full-width output](no_keep_output.md) when the destination omits TKEEP. Select [position-byte conversion](position_byte_conversion.md) at an endpoint that accepts data bytes but has no position-byte support.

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


## Independent clocks

axi4s_async_width_adapter runs the width adapter on s_clk, then queues complete MDW beats for m_clk. Metadata travels in the same FIFO entry as the data. Neither clock must be a multiple of the other. Assert reset before supplying traffic.

* DEPTH is the FIFO depth in output beats and must be a power of two of at least two. CAPACITY still counts lanes in the source packer. SYNC_STAGES sets the number of receiving-domain stages for each Gray pointer and reset release. Its minimum is two. The pointer synchronization adds latency to both data visibility and feedback of free space.
* Either active-low reset flushes both sides, including a stalled beat and a partially filled group. Connect s_link_rst_n and m_link_rst_n to the respective endpoints so they also discard partial packets. Reset release requires SYNC_STAGES local rising edges after both reset inputs go high. Resubmit interrupted packets from the beginning.
* The source may finish handing data to the adapter before delivery. Wait for the receiving handshake on the final TLAST before ending a transfer scenario. malformed is sticky in the source clock domain. The model does not simulate metastability or replace implementation CDC signoff.

### Integration with a 24-bit source and a 40-bit sink

Supply both clocks and reset inputs. Start the sink through its responder or serve task once. Bind the sink observer to the same sink interface using the exact parameter tuple.

~~~systemverilog
  axi4s_profile_pkg::sink_monitor #(40,8,8,10) sink_observer;
  logic s_clk,s_rst_n,m_clk,m_rst_n;
  wire s_link_rst_n,m_link_rst_n;
  wire ready,valid,last,accept,malformed;
  wire [39:0] data;
  wire [4:0] keep,strb;
  wire [7:0] id,dest;
  wire [9:0] user;
  axi4s_wide_source_if #(24,8,8,6) src_bus(s_clk,s_link_rst_n,ready);
  axi4s_async_width_adapter #(.DEPTH(8),.SYNC_STAGES(3),.SDW(24),.MDW(40),.U(2),.PER_BYTE(1)) bridge(
    s_clk,s_rst_n,m_clk,m_rst_n,src_bus.tvalid,src_bus.tlast,ready,
    src_bus.tdata,src_bus.tkeep,src_bus.tstrb,src_bus.tid,src_bus.tdest,src_bus.tuser,
    valid,last,accept,data,keep,strb,id,dest,user,malformed,s_link_rst_n,m_link_rst_n);
  axi4s_responder_if #(40,8,8,10) sink(m_clk,m_link_rst_n,valid,last,data,keep,strb,id,dest,user,accept);
  initial sink.per_byte_user=1;
~~~

## Passive observation in each clock domain

Use axi4s_profile_pkg::transfer_monitor with the wide source interface and axi4s_profile_pkg::sink_monitor with the responder interface. Set the virtual interface under vif for each monitor. Sampling uses the corresponding local rising edge. Neither monitor consumes responder policies.

observed publishes accepted beats. stall_cycles counts earlier samples with VALID asserted and READY not high. unstable reports a change to the beat while stalled. Unknown qualifiers or READY, invalid strobes or instability set status 1. interrupted publishes a pending beat withdrawn before acceptance or discarded during reset, with status 2 and accepted_count zero. Inspect withdrawn and reset_abort to distinguish the two cases. Use local cycle counts only within their clock domain. Beat counts can differ after conversion.

## Wide stream interleaving

See [route scheduling and complete or interrupted packet capture](routes.md).

## Stream switching

See [routing and null transfers](switch.md) for independent output arbitration, multicast delivery, null suppression and empty terminator folding.

## Switch configuration

See [compact ID mapping and independent output scheduling](switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Beat boundaries

See [Preserve source beat boundaries in AXI stream width conversion](beat_boundaries.md). Runtime qualification remains NOT_RUN.
