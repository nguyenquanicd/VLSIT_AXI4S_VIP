# AXI4-Stream responder

Parameterized stream sink with per-ID/destination interleaved assembly and programmable backpressure.

## Connection

Compile sim/axi4s_vip.f with UVM. Use axi4s_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The axi4s_responder component in axi4s_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default widths see the parameterized UVM integration guide.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual axi4s_responder_if)::set(this,"peer","vif",bus);
peer = axi4s_vip_pkg::axi4s_responder::type_id::create("peer",this);
~~~

Declare peer as axi4s_vip_pkg::axi4s_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use axi4s_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Legacy queue contents persist by default. Set flush_on_reset to discard stale policy entries.

One ready policy per beat. Request data contains kept bytes. Mask and side carry ceil(DW/256) low-to-high chunks of TKEEP and TSTRB per beat. A TUSER entry follows each set of TSTRB chunks. The sink inserts one idle cycle between beats.

## Limits

Select axi4s_width_adapter for one clock or axi4s_async_width_adapter for independent clocks. Match USER mapping on each side. Size the UVM watchdog for the entire stream including stalls. See [extension API](extensions.md) for details. No qualification results.

## Companion API

Use a dedicated responder interface to collect packets independently per TID/TDEST. Do not activate another sink on the same TREADY.

Use standalone interface tasks only with the corresponding driver quiescent, reset released and an external timeout. Do not run a second service loop on the same pins.


## Extended profile

[Parameterized source and sink with packet reassembly](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Wide UVM stream source with typed sidebands

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Back-to-back stream transfers and multiword IDs

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## UVM multi-beat streaming with per-beat routing

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Active and passive UVM stream observation

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.


## Per-route backpressure

Set route_delays and clear continuous_ready. The key concatenates TID above TDEST. The target waits for TVALID before selecting the per-beat delay and falls back to next_reply on a miss. For route widths above 64 bits use the interface method directly with the full key. Unknown route or invalid qualifiers report code 2.

Call peer.post_key(key,response) or bus.post_key(key,response) before the selection point. Each key has its own FIFO. The call stores a packet copy. One matching selection consumes one entry. A keyed response does not create a reactive handshake. Configure blocking_reply only if the normal fallback packet can be provided in time.

### Reset and ownership

Each observation is a packet snapshot with a monotonically increasing ticket and the current reset epoch. The UVM post method copies its argument. Configure flush_on_reset before service to discard pending requests and queued responses at an asserted reset during service. This includes any keyed policies, AXI read replies, UART mirror or USB endpoint queues present in this interface. Configuration tables and mapped storage remain separate. The default retains queued traffic. Direct users can call discard_queued while service is quiescent. Runtime qualification remains deferred.


## Parameterized UVM integration

DW, IW, TW and UW specialize the sink interface. The typed post_key argument has IW+TW bits. With route_delays enabled, concatenate TID and TDEST without truncation. Use id_words and dest_words for the complete route in observations. The example route is 72 bits. The wide source is in axi4s_profile_pkg.

See [interface types and example](typed_uvm.md).


## Stream width conversion

See [byte ordering, USER layout and partial transfers](width_adapter.md).

## Segmented reception

Use [segment delivery and consumer credits](segments.md) to stream long interleaved frames through the pin or UVM responder. Both controls default to zero.
