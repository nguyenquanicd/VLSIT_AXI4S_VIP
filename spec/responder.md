# AXI4-Stream responder

Parameterized stream sink with per-ID/destination interleaved assembly and programmable backpressure.

## Connection

Compile sim/axi4s_vip.f with UVM. Use axi4s_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The axi4s_responder component in axi4s_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default interface parameters, call serve directly from the testbench instead of using the default-width component.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual axi4s_responder_if)::set(this,"peer","vif",bus);
peer = axi4s_vip_pkg::axi4s_responder::type_id::create("peer",this);
~~~

Declare peer as axi4s_vip_pkg::axi4s_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use axi4s_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Queue contents persist across reset so the testbench must remove stale policy entries before deassertion.

One ready policy per beat. Request data contains kept bytes. Mask and side carry ceil(DW/256) low-to-high chunks of TKEEP and TSTRB per beat. A TUSER entry follows each set of TSTRB chunks. The sink inserts one idle cycle between beats.

## Limits

Use matching byte-aligned widths on source and sink. Size the UVM watchdog for the entire stream including stalls. See [extension API](extensions.md) for details. No qualification results.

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
