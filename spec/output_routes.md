# AXI4-Stream output routing and weighted grants

The optional axi4s_switch parameters follow ID_BASE. Defaults preserve all connections, global identifiers and one grant per turn. Connectivity and weights apply to all ID modes, both FIFO modes and unicast or multicast.

## Connectivity and TID translation

CONNECT[j][i] enables source i on output j before TDEST matching. A source with no matching enabled route sets unmapped on acceptance. With MULTICAST disabled, two or more enabled matches set ambiguous. Disabled paths do not consume ID space in local mode.

With MAP_IDS and LOCAL_IDS enabled, input i must send IDs within ID_FIRST[i] through ID_LAST[i]. For each connected output j the switch adds the input offset from ID_FIRST[i] to PORT_BASE[j][i]. The complete translated interval must fit MW bits. Intervals may repeat on different outputs. The switch rejects overflow, unknown bounds or overlapping intervals on one output at startup. ID_BASE is ignored in local mode.

Call decode_port_id with the output number and observed ID to recover the source and original ID in any mode. Invalid ports, unknown IDs and holes return false. The older decode_id returns false in local mode because the output is required. When collecting multiple outputs, keep the port index in the stream key. TDEST passes through unchanged by default.

## Per-output arbitration

WEIGHT[j][i] sets the maximum consecutive beat grants per turn under contention. Every enabled route needs a positive weight. The output loads its holding register once per grant and spends no credit while stalled. If the preferred source has no eligible beat, arbitration scans the other sources immediately. A grant to a different source forfeits unused credit. If no source can advance the cursor and credit are retained. Reset clears both. These are beat weights, so a short final beat consumes one grant. TLAST does not lock a packet. Each multicast recipient uses its own cursor and credit. OUTPUT_BYPASS allows later beats to progress around stalled copies subject to input FIFO capacity.

## Three inputs sharing two output namespaces

Masks default to wildcard. Source 1 sends to both outputs. Its ID 81h becomes 5 on output 0 and 1 on output 1. Sources 0 and 2 each have one route. Each output needs eight IDs although the three input windows together contain twelve. Under continuous contention output 0 grants sources 0 and 1 in a 1 to 3 ratio, while output 1 grants sources 1 and 2 in a 1 to 2 ratio when all are eligible.

~~~systemverilog
  logic clk,rst_n;
  logic [2:0] s_valid,s_last,s_ready,malformed,unmapped,ambiguous;
  logic [1:0] m_valid,m_last,m_ready;
  logic [2:0][31:0] s_data;
  logic [1:0][31:0] m_data;
  logic [2:0][3:0] s_keep,s_strb;
  logic [1:0][3:0] m_keep,m_strb;
  logic [2:0][7:0] s_id,s_dest,s_user;
  logic [1:0][7:0] m_dest,m_user;
  logic [1:0][2:0] m_id;
  axi4s_switch #(.NS(3),.NM(2),.MW(3),.MULTICAST(1),.OUTPUT_BYPASS(1),
    .CONNECT('{3'b011,3'b110}),.MAP_IDS(1),.LOCAL_IDS(1),
    .ID_FIRST('{8'h10,8'h80,8'hf0}),.ID_LAST('{8'h13,8'h83,8'hf3}),
    .PORT_BASE('{'{0,4,0},'{0,0,4}}),
    .WEIGHT('{'{1,3,0},'{0,1,2}})) fabric(.*);
  always @(posedge clk) for(int j=0;j<2;j++) if(rst_n && m_valid[j] && m_ready[j]) begin
    int unsigned src;
    logic [7:0] tid;
    if(fabric.decode_port_id(j,m_id[j],src,tid))
      $display("output %0d source %0d original ID %h",j,src,tid);
  end
~~~

Simulation and independent RTL qualification are pending.

## Per-output packet arbitration

See [Arbitrate AXI stream packets independently on selected switch outputs](packet_arbitration.md). Runtime qualification remains NOT_RUN.

## Per-output FIFO bypass

See [Select AXI stream FIFO bypass separately for each switch output](switch_bypass.md). Runtime qualification remains NOT_RUN.

## Per-path TDEST routing

See [Match and translate stream destinations independently per switch path](switch_destinations.md). Runtime qualification remains NOT_RUN.

## Switch routing by TID and TDEST

See [AXI4-Stream switch routing by TID and TDEST](switch_stream_routes.md). Runtime qualification remains NOT_RUN.
