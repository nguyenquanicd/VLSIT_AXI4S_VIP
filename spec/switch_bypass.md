# Per-output FIFO bypass

Use `BYPASS_PORTS[j]` to select how output j searches an input FIFO. A clear bit restricts the search to the head of each input FIFO. A set bit allows the search to skip entries without a copy for this output. When the output is packet-locked, its search can also skip entries that belong to a different ID or destination.

The default replicates `OUTPUT_BYPASS` over all output bits. An explicit `BYPASS_PORTS` mask takes precedence. The switch reclaims fully delivered entries with stable compaction whenever any output enables bypass. An entry with one or more pending multicast recipients remains in its original order relative to the other buffered entries.

A strict output can wait behind an earlier beat pending on another output. On a strict and packet-locked output, present each packet contiguously within its input FIFO. A bypass-enabled and packet-locked output can search for matching continuations in the same input. Allow space for intervening beats and finish each packet with TLAST.

The first example combines multicast, per-port connectivity, weighted arbitration, and packet lock with bypass on output zero and strict FIFO order on output one. The next two instances use global bypass and override global bypass with an all-strict mask.


~~~systemverilog

  axi4s_switch #(.NS(2),.NM(2),.DEPTH(8),.MULTICAST(1),
    .PACKET_LOCK(2'b01),.BYPASS_PORTS(2'b01),
    .CONNECT('{2'b11,2'b01}),.WEIGHT('{'{2,1},'{1,1}})) mixed ();
  axi4s_switch #(.NS(2),.NM(2),.OUTPUT_BYPASS(1)) legacy ();
  axi4s_switch #(.NS(2),.NM(2),.OUTPUT_BYPASS(1),.BYPASS_PORTS(2'b00)) strict ();

~~~


Runtime qualification remains NOT_RUN.

## Per-path TDEST routing

See [Match and translate stream destinations independently per switch path](switch_destinations.md). Runtime qualification remains NOT_RUN.
