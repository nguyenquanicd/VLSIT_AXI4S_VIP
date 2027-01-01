# AXI4-Stream routing and null transfers

## Routing

axi4s_switch is a synchronous simulation component. Set NS and NM to the input and output counts. All ports use DW data bits, TW destination bits and UW user bits. Each input uses IW identifier bits. By default an output prepends the zero-based source index to TID, so configure the receiver for IW + $clog2(NS) bits. TDEST, TUSER, TKEEP, TSTRB, TDATA and TLAST pass through by default. Output paths can apply destination mapping, [per-byte TUSER width matching](switch_user_widths.md) and [position-byte conversion](position_byte_conversion.md).

* Output j matches when TDEST and BASE[j] agree at every set bit of MASK[j]. The default single output accepts every destination. A zero mask is a wildcard. With multiple outputs configure every match or explicitly enable multicast.
* MULTICAST defaults to zero. Multiple matches then drop the accepted beat and set ambiguous for that input. No match sets unmapped. Unknown route, LAST or qualifiers and strobes outside KEEP set malformed and drop the beat. All three indications are sticky until reset. A dropped beat can interrupt a packet.
* Set MULTICAST to one to copy a beat to every matching output. Each output has its own holding register and round-robin cursor. A stalled register holds its payload. A free output may accept a different source while another output stalls. Default arbitration is per beat and permits interleaving. Use the [Continuous_Packets profile](continuous_packets.md) for packet-only arbitration on all outputs.
* DEPTH counts beats per input, excluding output registers. With OUTPUT_BYPASS disabled each input retains its head until all selected registers have received one copy. A stalled recipient can therefore delay later input beats, including those for other destinations. A full FIFO waits until the cycle after space becomes available before accepting again. Use DEPTH of at least two for continuous traffic.
* Reset clears buffered beats, partial multicast deliveries, output valid and flags. Assert reset before traffic and reset packet collectors together. To cross clock domains, place an asynchronous adapter on each affected output with the selected output ID width. Coordinate reset across all connected branches.

## Example

Two inputs use 40-bit IDs. Destinations 10h through 17h reach output zero. Destinations 18h through 1Fh reach both outputs. The converter illustrates the matching post-switch transaction type with two USER bits per byte. Connect each source and sink to its own array index.

~~~systemverilog
  import axi4s_profile_pkg::*;
  logic clk,rst_n;
  logic [1:0] s_valid,s_last,s_ready,m_valid,m_last,m_ready;
  logic [1:0][23:0] s_data,m_data;
  logic [1:0][2:0] s_keep,s_strb,m_keep,m_strb;
  logic [1:0][39:0] s_id;
  logic [1:0][40:0] m_id;
  logic [1:0][7:0] s_dest,m_dest;
  logic [1:0][5:0] s_user,m_user;
  logic [1:0] malformed,unmapped,ambiguous;
  axi4s_switch #(.NS(2),.NM(2),.DW(24),.IW(40),.UW(6),.DEPTH(3),
    .BASE('{8'h10,8'h18}),.MASK('{8'hf0,8'hf8}),.MULTICAST(1)) fabric(.*);

  typedef width_converter #(24,40,41,8,2,1,1,1,1) converter_t;
  function automatic bit repack(converter_t::src_t stream_in,output converter_t::dst_t result);
    return converter_t::convert(stream_in,result);
  endfunction
~~~

## Null transfer policy

The optional DROP_NULL and FOLD_LAST parameters follow the existing positional parameters of width_converter, axi4s_width_adapter and axi4s_async_width_adapter. Both default to zero. Use COMPACT=1 to enable either policy. See the [Arm AXI4-Stream specification](https://documentation-service.arm.com/static/642583d7314e245d086bc8c9?token=#page=26) for byte and packet boundary rules.

* DROP_NULL discards an all-zero KEEP beat only when LAST is clear. Enable it only when the application allows discarding any beat-level USER information on these transfers. Position bytes remain present.
* FOLD_LAST moves an empty terminator onto the immediately preceding buffered nonempty group with the same ID and destination, matching beat-level USER and no prior LAST. Per-byte USER has no associated lane on an empty beat. An isolated empty packet keeps its own terminator. A beat already in the output register cannot be changed, even under backpressure. Physical and offline beat counts may differ.
* The offline converter marks its result stream_only. If all beats disappear, the typed driver completes with zero accepted beats and no pin activity. Clear stream_only before reusing that object for a scalar transfer.

Implementation only. Functional qualification remains pending.

## Switch configuration

See [compact ID mapping and independent output scheduling](switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Per-output routing

See [output routing and weighted grants](output_routes.md) for source connectivity, port-specific TID translation and independent multicast weights.

## Beat boundaries

See [Preserve source beat boundaries in AXI stream width conversion](beat_boundaries.md). Runtime qualification remains NOT_RUN.

## Per-output packet arbitration

See [Arbitrate AXI stream packets independently on selected switch outputs](packet_arbitration.md). Runtime qualification remains NOT_RUN.

## Per-output FIFO bypass

See [Select AXI stream FIFO bypass separately for each switch output](switch_bypass.md). Runtime qualification remains NOT_RUN.

## Per-path TDEST routing

See [Match and translate stream destinations independently per switch path](switch_destinations.md). Runtime qualification remains NOT_RUN.

## Switch routing by TID and TDEST

See [AXI4-Stream switch routing by TID and TDEST](switch_stream_routes.md). Runtime qualification remains NOT_RUN.
