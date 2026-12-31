# AXI4S parameterized UVM integration

DW, IW, TW and UW specialize the sink interface. The typed post_key argument has IW+TW bits. With route_delays enabled, concatenate TID and TDEST without truncation. Use id_words and dest_words for the complete route in observations. The example route is 72 bits. The wide source is in axi4s_profile_pkg.

Import uvm_pkg. Set the exact same parameter tuple on the interface, virtual interface and responder. Call connect_peer during build. The existing unparameterized responder class retains its factory name and default dimensions. The typed wrapper exposes the same observed and response policy methods.

## Integration example

~~~systemverilog
typedef axi4s_vip_pkg::axi4s_typed_responder #(512,40,32,80) peer_t;
typedef virtual axi4s_responder_if #(512,40,32,80) bus_t;
peer_t peer;
function void connect_peer(uvm_component env,bus_t bus);
  uvm_config_db #(bus_t)::set(env,"peer","vif",bus);
  peer=peer_t::type_id::create("peer",env);
endfunction
~~~

The example is a compilation reference. Runtime qualification is deferred.


## Stream width conversion

See [byte ordering, USER layout and partial transfers](width_adapter.md).


## Independent stream clocks

See [FIFO settings, reset propagation and sink observation](width_adapter.md#independent-clocks).

## Wide stream interleaving

See [route scheduling and complete or interrupted packet capture](routes.md).

## Stream switching

See [routing and null transfers](switch.md) for independent output arbitration, multicast delivery, null suppression and empty terminator folding.

## Switch configuration

See [compact ID mapping and independent output scheduling](switch_ids.md) for restricted source ranges, inverse lookup and multicast queue behavior.

## Byte scheduling

See [Schedule typed streams by byte deficit with packet locking and source gaps](byte_scheduling.md). Runtime qualification remains NOT_RUN.
