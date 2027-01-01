# AXI4-Stream output without TKEEP

Enable `OUTPUT_NO_KEEP` on the synchronous or asynchronous width adapter or on the offline UVM `width_converter`. The mode removes null lanes and emits only full-width beats. Every emitted TKEEP bit is one, so the receiver can omit TKEEP. Position bytes retain TSTRB semantics. If the receiver also omits TSTRB, configure `POSITION_AS_DATA` for position-byte substitution.

Within each group the adapter keeps the existing route, USER compatibility and packet-boundary rules. It drops non-terminal all-null beats when beat-boundary preservation is disabled. It folds a compatible all-null TLAST into a preceding buffered beat. For example, two accepted bytes followed by two more bytes and then an otherwise empty TLAST produce one four-byte terminal output on a 32-bit destination.

For a stream that can supply TLAST, a full non-terminal candidate waits for lookahead in case the next transfer ends its packet without data. Size `CAPACITY` to at least one input beat plus one output beat. The mode ignores age-based partial flushes. If the source has no TLAST and `NO_LAST_PERIOD=0`, full beats can progress without lookahead. The offline converter knows the end of its input list and can emit a final full beat without that lookahead.

A boundary with fewer bytes than the destination width, or an empty terminator with no compatible predecessor, cannot be encoded on this output. The pin adapter latches `malformed` and stops accepting new input until reset. Output already offered stays valid through its handshake. A previously transferred prefix remains visible on the destination. The offline converter returns failure and a null output for an unrepresentable stream. Keep the ordinary TKEEP path for streams that can end with a partial or empty packet.

[Arm AMBA AXI-Stream Specification, optional TKEEP and null bytes](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=24)

Runtime qualification remains NOT_RUN.
