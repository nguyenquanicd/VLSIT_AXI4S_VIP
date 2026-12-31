# Per-output packet arbitration

Set the bit of PACKET_LOCK for each output that requires contiguous packet delivery. Other outputs use the existing beat arbitration. The switch locks a packet to the input index, original TID and TDEST when the first nonterminal beat enters the output holding register. Only matching continuations can enter that output until a matching TLAST is loaded. The holding register keeps the final beat stable until it handshakes, and only then can the next packet become visible.

WEIGHT counts complete packets on a locked output and beats on other outputs. A one-beat packet consumes one packet grant. Idle gaps in the locked packet leave the output idle. Each multicast recipient keeps its own lock, cursor and credit. A reset clears all locks and drops buffered data.

With OUTPUT_BYPASS disabled, supply contiguous packets on each input to a locked output. The FIFO head can block continuations behind another route. With OUTPUT_BYPASS enabled, the arbiter can choose a matching continuation behind unrelated entries while preserving order within the locked stream. Provide enough input FIFO depth for intervening beats and ensure each locked packet eventually supplies TLAST. An unfinished packet keeps its output reserved until reset.

The example locks output zero and uses beat arbitration on output one. Both outputs receive multicast copies, and only output zero interprets its weights as packet counts.

~~~systemverilog
  axi4s_switch #(.NS(2),.NM(2),.DEPTH(8),.MULTICAST(1),
    .OUTPUT_BYPASS(1),.PACKET_LOCK(2'b01),
    .WEIGHT('{'{1,2},'{1,1}})) fabric ();
~~~


Runtime qualification remains NOT_RUN.

## Per-output FIFO bypass

See [Select AXI stream FIFO bypass separately for each switch output](switch_bypass.md). Runtime qualification remains NOT_RUN.

## Per-path TDEST routing

See [Match and translate stream destinations independently per switch path](switch_destinations.md). Runtime qualification remains NOT_RUN.
