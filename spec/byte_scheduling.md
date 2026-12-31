# Byte-weighted source scheduling

Use [interleave_seq](routes.md) with byte_weighted set for deficit round robin. Each input still represents one unique TID and TDEST pair. Inputs must end at TLAST. The sequence plans all beats before issuing the command.

* Each round adds quantum[i] credits per active input, defaulting to DW/8. In byte mode every quantum must be positive. Unused credits carry over to the next round. The planner skips rounds where no route can afford its next unit.
* A beat costs one credit per asserted TKEEP bit, including position bytes. An all-null beat costs one credit to bound the number of empty beats per turn. With packet_atomic set the whole packet must fit before any beat is selected. The scheduler can send several packets in one turn if credit permits.
* With byte_weighted clear, the original beat-count policy applies. Setting packet_atomic in this mode selects one whole packet per turn on all routes regardless of quantum.
* Set transfer_item.gaps to an empty queue or one idle cycle count per explicit beat. The driver holds TVALID low for these cycles before presenting the beat. A gap delays the entire scheduled stream. TREADY stalls extend the transfer independently. Set the watchdog for both.
* owner records the planned input index for each beat. accepted, accepted_bytes and accepted_packets count handshakes, kept bytes and TLAST handshakes per input. A null terminator counts as a packet completion and zero bytes. Counters reflect the accepted prefix after interruption.

In this example the first round selects the one-byte packet from B. In round two A can afford its six-byte packet, followed by the empty terminator from B. The two idle cycles occur between the beats of A.

~~~systemverilog
  import axi4s_profile_pkg::*;
  typedef transfer_item #(32,12,8,4) item_t;
  task automatic example(source_agent #(32,12,8,4) src);
    interleave_seq #(32,12,8,4) s=new();
    item_t a=new("a"),b=new("b");
    a.stream.push_back('{32'h04030201,4'hf,4'hf,12'h123,8'h04,4'h1,0});
    a.stream.push_back('{32'h0605,4'h3,4'h1,12'h123,8'h04,4'h2,1});
    b.stream.push_back('{32'h08,4'h1,4'h1,12'h456,8'h04,4'h3,1});
    b.stream.push_back('{32'h0,4'h0,4'h0,12'h456,8'h04,4'h0,1});
    a.gaps='{0,2};
    s.inputs='{a,b}; s.quantum='{3,1};
    s.byte_weighted=1; s.packet_atomic=1;
    s.start(src.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Queued descriptors per stream route

See [Queue multiple AXI stream descriptors on the same route](same_route_queue.md). Runtime qualification remains NOT_RUN.
