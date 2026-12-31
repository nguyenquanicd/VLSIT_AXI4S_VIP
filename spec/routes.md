# Interleaved typed AXI4-Stream packets

## Source scheduling

Use interleave_seq from axi4s_profile_pkg with the same DW, IW, TW and UW as the source agent. Supply one transfer_item per distinct {TID,TDEST}. Its stream queue can contain several complete packets on that route. The last beat of each queue must assert TLAST. A null-only terminating beat is valid. The planner rejects empty lists, unknown qualifiers or routes, illegal strobes and incomplete queues before driving. Repeated routes require `queue_same_route`.

The default is one beat per route per round. An optional quantum entry sets the maximum beats per turn for that route. Zero reserves the turn through TLAST. A packet boundary always ends the turn. Finished routes leave rotation. plan() builds command without sending. Starting the sequence rebuilds the plan and submits one item. owner maps each scheduled beat to its input index. accepted returns handshake counts per input even on interruption. Budget the driver watchdog for the entire schedule.

~~~systemverilog
  import axi4s_profile_pkg::*;
  typedef transfer_item #(24,40,32,6) item_t;
  task automatic send_routes(source_agent #(24,40,32,6) src);
    interleave_seq #(24,40,32,6) seq=new();
    item_t a=new("a"),b=new("b");
    a.stream.push_back({24'h112233,3'b111,3'b101,40'h100000001,32'd4,6'h03,1'b0});
    a.stream.push_back({24'h445566,3'b001,3'b001,40'h100000001,32'd4,6'h02,1'b1});
    b.stream.push_back({24'h000000,3'b000,3'b000,40'h200000001,32'd4,6'h00,1'b1});
    seq.inputs.push_back(a); seq.inputs.push_back(b);
    seq.quantum='{1,0};
    seq.start(src.sequencer);
  endtask
  function automatic void consume(item_t pkt);
    logic [7:0] bytes[$];
    bit positions[$];
    if(pkt.extract_lanes(bytes,positions))
      $display("id %h dest %h retained %0d",pkt.id,pkt.dest,bytes.size());
  endfunction
~~~

The two routes share their low ID bits. Their distinct upper bits keep their packets separate. The second route carries an empty packet. In the first route, the middle lane of the first beat is a position byte.

## Passive assembly

transfer_monitor and sink_monitor expose packets and partial_packets alongside observed and interrupted. Connect a subscriber of the same transfer_item type to each desired port. Assembly uses handshakes and the full concatenated route. A stalled transfer contributes one beat when accepted. Each accepted beat retains its four-state payload, qualifiers, USER and LAST in stream. The scalar fields describe the latest beat. stall_cycles sums the stalls of the accepted beats.

A known TLAST closes the route and publishes on packets. Inspect status before consuming. Status 1 flags an unstable transfer, an unknown control or an invalid qualifier. Unknown routes produce a separate partial item and mark every open packet suspect. Unknown TLAST interrupts its own route. A withdrawn beat is reported on interrupted without becoming part of any accepted packet.

Configure both monitor types through uvm_config_db on the monitor instance.

* bit assemble_packets defaults to one. Disable it for beat-only capture.
* int unsigned packet_limit defaults to 65536 retained beats per route. Zero disables it. Reaching the limit without TLAST publishes status 3 on partial_packets.
* int unsigned packet_timeout defaults to zero (disabled). A positive value sets the maximum gap between accepted beats on one route in local clock cycles. Stalls and other routes count. Exceeding the gap publishes status 4.
* After timeout, overflow or unknown TLAST, assembly discards that route through the next accepted TLAST. Beat observation continues. A sampled reset reports open packets with status 2 and clears all route state.

extract_lanes returns retained bytes in lane order with one position flag per byte. It omits null lanes and accepts empty terminated packets. Use stream for exact USER mapping. With an asynchronous width adapter, configure monitors for their local widths and clocks, use the local link resets and allow for buffering when choosing timeouts. Packet boundaries can span a different number of beats on either side.

Runtime qualification is deferred.

## Stream switching

See [routing and null transfers](switch.md) for independent output arbitration, multicast delivery, null suppression and empty terminator folding.

## Switch configuration

See [compact ID mapping and independent output scheduling](switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Segmented reception

Use [segment delivery and consumer credits](segments.md) to stream long interleaved frames through the pin or UVM responder. Both controls default to zero.

## Byte scheduling

See [Schedule typed streams by byte deficit with packet locking and source gaps](byte_scheduling.md). Runtime qualification remains NOT_RUN.

## Sink windows

See [Capture interleaved AXI stream beats under cyclic sink backpressure](sink_windows.md). Runtime qualification remains NOT_RUN.

## Queued descriptors per stream route

See [Queue multiple AXI stream descriptors on the same route](same_route_queue.md). Runtime qualification remains NOT_RUN.
