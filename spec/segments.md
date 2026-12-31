# Segmented reception and consumer backpressure

Configure axi4s_responder_if before serve(). Leave both controls at zero to preserve the whole-packet API with unlimited outstanding deliveries.

| Option | Effect |
| --- | --- |
| segment_beats | Publish after this many accepted beats on one route or at TLAST, whichever comes first. Zero waits for TLAST. |
| credit_limit | Cap deliveries awaiting application acknowledgement across all routes. Zero disables credit tracking. |

```systemverilog
  logic clk,rst_n,ready;
  axi4s_wide_source_if #(64,40,12,16) src(clk,rst_n,ready);
  axi4s_responder_if #(64,40,12,16) sink(clk,rst_n,
    src.tvalid,src.tlast,src.tdata,src.tkeep,src.tstrb,
    src.tid,src.tdest,src.tuser,ready);
  initial begin
    sink.continuous_ready=1;
    sink.per_byte_user=1;
    sink.segment_beats=16;
    sink.credit_limit=4;
    sink.serve();
  end
  initial forever begin
    axi4s_responder_pkg::packet p;
    sink.requests.get(p);
    // Consume or copy this segment before returning its credit.
    repeat(5) @(posedge clk);
    if(p.credit_required && !sink.acknowledge(p) &&
       rst_n===1 && p.epoch==sink.reset_epoch)
      $error("Unexpected credit return failure");
  end
```

## Reassembly

Each full-width TID and TDEST pair has independent state. Group deliveries by epoch and frame_id. Use ticket for an individual delivery. count, byte_beat and byte_lane describe the segment. Add beat_offset to byte_beat to recover packet beat numbers. Add byte_offset to a data index for the packet position among kept bytes, including position bytes. TKEEP, TSTRB, TUSER and user_of_byte retain the [existing encoding](extensions.md).

last_sample carries the terminal beat's four-state TLAST. A zero means more beats follow. A one closes the frame, including a null-only final beat or an exact segment boundary. Unknown TLAST closes a malformed frame. Code 2 propagates through subsequent segments after a framing error. Unknown route bits produce a separate one-beat error notification without modifying known routes. Discard that notification after returning any required credit.

## Consumer ownership

When credit_required is set, call acknowledge with the original unmodified handle after processing each delivery, including nonfinal and malformed segments. Waiting for the final segment before releasing earlier credits can deadlock. The typed UVM responder exposes the same method and outstanding_deliveries(). Designate one subscriber of observed to return credits. Acknowledging a copy, stale handle or already released ticket returns false. Mailbox dequeue alone does not release a credit.

The sink checks capacity before accepting more data. It can stop all routes when full even with continuous_ready enabled. Delay policies remain independent in noncontinuous mode. credit_stalls counts falling edges held off by the limit. The limit bounds published unacknowledged deliveries. Each open route may additionally retain one partial segment. Budget the number of distinct active routes separately.

Reset releases all credits and discards unfinished route state. Discard incomplete frames from previous epochs. Set flush_on_reset to clear queued deliveries and policies too. Runtime qualification remains NOT_RUN.

## Sink windows

See [Capture interleaved AXI stream beats under cyclic sink backpressure](sink_windows.md). Runtime qualification remains NOT_RUN.
