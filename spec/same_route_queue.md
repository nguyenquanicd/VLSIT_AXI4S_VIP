# Queued descriptors per stream route

Set `queue_same_route` on `interleave_seq` to submit several input items with the same full TID and TDEST. Each item still describes a nonempty, single-route stream ending in TLAST. The sequence queues items of the same route in input order. A successor can start when all beats of the preceding item on its route have been placed in the schedule. Other routes remain eligible while that predecessor runs.

Each input retains its individual quantum, gaps and accounting. A queued successor starts with fresh byte credits once it becomes eligible. Both beat-count and byte-weighted scheduling support queued routes, with or without packet-atomic turns. Idle gaps still apply to the resulting physical stream. The default keeps the distinct-route input validation.

The `owner` queue identifies each scheduled beat's original input item. The `accepted`, `accepted_bytes` and `accepted_packets` counts remain per input item, even where several share TID and TDEST. These counts describe the accepted prefix when reset or timeout interrupts the item.

The example places two descriptors on one route and uses byte-weighted, packet-atomic turns while a second route shares the stream.


~~~systemverilog

  import axi4s_profile_pkg::*;
  typedef transfer_item #(32,12,8,4) item_t;
  task automatic example(source_agent #(32,12,8,4) src);
    interleave_seq #(32,12,8,4) seq=new();
    item_t first=new("first"),second=new("second"),other=new("other");
    first.stream.push_back('{32'h01020304,4'hf,4'hf,12'h123,8'h07,4'h0,0});
    first.stream.push_back('{32'h00000005,4'h1,4'h1,12'h123,8'h07,4'h1,1});
    second.stream.push_back('{32'h00000017,4'h1,4'h1,12'h123,8'h07,4'h2,1});
    other.stream.push_back('{32'h00000023,4'h1,4'h1,12'h124,8'h07,4'h3,1});
    second.gaps='{2};
    seq.inputs='{first,other,second};
    seq.quantum='{2,1,3};
    seq.queue_same_route=1;
    seq.byte_weighted=1;
    seq.packet_atomic=1;
    seq.start(src.sequencer);
  endtask

~~~


Runtime qualification remains NOT_RUN.
