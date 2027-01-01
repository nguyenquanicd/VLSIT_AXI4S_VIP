# Per-path TDEST routing

For output j and source i, set `DEST_OVERRIDE[j][i]` to select the corresponding `PORT_DEST_BASE[j][i]` and `PORT_DEST_MASK[j][i]`. A clear bit uses the output-wide BASE and MASK. Connectivity still gates every path. The switch matches the original TDEST against each enabled path before deciding whether the beat is unmapped, unicast, multicast or ambiguous.

Use `PORT_DEST_XOR[j][i]` to translate a copy on output j. A zero mask preserves TDEST. Translation takes place when the output holding register receives its copy. The buffer and packet locks continue to use the original TID and TDEST. Each path uses a reversible mapping, so distinct destinations at the same input remain distinct at that output.

Call `decode_port_route` with the output number and observed TID and TDEST to recover the input and both original fields. The function checks connectivity and the recovered destination against the same rule used for admission. Invalid IDs or destinations return false. The existing `decode_port_id` continues to decode TID independently of destination.

In the example, source zero can multicast destinations 20h through 2Fh with different aliases on the two branches. Source one uses different ingress masks on those outputs. Per-output ID mapping, packet lock and FIFO bypass remain independently selectable.


~~~systemverilog

  axi4s_switch #(.NS(2),.NM(2),.DEPTH(8),.MULTICAST(1),
    .PACKET_LOCK(2'b01),.BYPASS_PORTS(2'b01),
    .MAP_IDS(1),.LOCAL_IDS(1),
    .ID_LAST('{8'h0f,8'h0f}),
    .PORT_BASE('{'{9'h000,9'h010},'{9'h010,9'h000}}),
    .DEST_OVERRIDE('{2'b11,2'b11}),
    .PORT_DEST_BASE('{'{8'h20,8'h40},'{8'h20,8'h60}}),
    .PORT_DEST_MASK('{'{8'hf0,8'hf0},'{8'hf0,8'hf0}}),
    .PORT_DEST_XOR('{'{8'h80,8'h00},'{8'h40,8'h00}})) fabric ();
  task automatic decode_copy(input logic [8:0] tid,input logic [7:0] dest);
    int unsigned source;
    logic [7:0] original_id,original_dest;
    if(fabric.decode_port_route(1,tid,dest,source,original_id,original_dest))
      $display("source=%0d TID=%h TDEST=%h",source,original_id,original_dest);
  endtask

~~~


Runtime qualification remains NOT_RUN.

## Switch routing by TID and TDEST

See [AXI4-Stream switch routing by TID and TDEST](switch_stream_routes.md). Runtime qualification remains NOT_RUN.
