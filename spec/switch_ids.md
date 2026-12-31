# Compact stream IDs and independent multicast progress

The existing axi4s_switch defaults to prefixing the source index and arbitrating each FIFO head. MAP_IDS and OUTPUT_BYPASS can be enabled independently.

## Two sources with 40-bit identifiers and a four-bit output

~~~systemverilog
  logic clk,rst_n;
  logic [1:0] s_valid,s_last,s_ready,m_valid,m_last,m_ready;
  logic [1:0][23:0] s_data,m_data;
  logic [1:0][2:0] s_keep,s_strb,m_keep,m_strb;
  logic [1:0][39:0] s_id;
  logic [1:0][3:0] m_id;
  logic [1:0][7:0] s_dest,m_dest;
  logic [1:0][5:0] s_user,m_user;
  logic [1:0] malformed,unmapped,ambiguous;
  axi4s_switch #(.NS(2),.NM(2),.DW(24),.IW(40),.MW(4),.UW(6),.DEPTH(8),
    .MAP_IDS(1),.OUTPUT_BYPASS(1),.MULTICAST(1),
    .ID_FIRST('{40'h8000000000,40'hfffffffff8}),
    .ID_LAST('{40'h8000000007,40'hffffffffff}),
    .ID_BASE('{4'h0,4'h8}),
    .BASE('{8'h10,8'h18}),.MASK('{8'hf0,8'hf8})) fabric(.*);
  always @(posedge clk) if(rst_n && m_valid[0] && m_ready[0]) begin
    int unsigned source_index;
    logic [39:0] original_id;
    if(fabric.decode_id(m_id[0],source_index,original_id))
      $display("input %0d TID %h",source_index,original_id);
  end
~~~

Each source in this example uses eight consecutive identifiers. Input zero maps to output IDs 0 through 7. Input one maps to 8 through 15. A destination of 10h reaches output zero. A destination of 18h reaches both outputs. Configure downstream monitors, sinks and width adapters with IW equal to MW.

## Static mapping

* Set MAP_IDS and provide one inclusive ID_FIRST to ID_LAST range and one ID_BASE per input. The output is ID_BASE plus the input ID minus ID_FIRST. Only the configured intervals are representable. The mapping is independent of destination and remains fixed throughout all packets.
* The switch rejects unknown, reversed, overflowing or overlapping ranges at initialization. With mapping disabled MW must accommodate the full input identifier and source index. The default is IW plus $clog2(NS).
* An accepted known ID outside its range is dropped and sets the input's sticky unmapped flag. An unknown ID sets malformed. Such drops can interrupt packet assembly. Reset clears flags and buffers.
* decode_id returns the original source index and TID for either encoding. It returns zero for unknown or unassigned IDs. Consult the outputs only on success.

## Output scheduling

With OUTPUT_BYPASS enabled, each output searches for the oldest beat from each input still owed to that output. Round-robin arbitration chooses among eligible inputs. A stalled output holds its current beat stable. Other outputs can advance beyond an older multicast beat after receiving their own copy. Every input-to-output path retains beat order. Different outputs can finish the same packet at different times.

The switch compacts each input queue after arbitration, preserving order and freeing every fully delivered entry. A full input waits until the following cycle to advertise space. DEPTH remains a hard limit. A permanently stalled recipient can still fill the queue if enough pending beats target it. The switch does not drop those copies to obtain space.

Static compilation only. Functional qualification is pending.

## Per-output routing

See [output routing and weighted grants](output_routes.md) for source connectivity, port-specific TID translation and independent multicast weights.

## Per-output packet arbitration

See [Arbitrate AXI stream packets independently on selected switch outputs](packet_arbitration.md). Runtime qualification remains NOT_RUN.
