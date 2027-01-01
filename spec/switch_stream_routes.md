# AXI4-Stream switch routing by TID and TDEST

Use PORT_TID_BASE and PORT_TID_MASK to add a match on the original TID for each output and input pair. An output receives a copy when its connectivity, TDEST rule and masked TID rule all match. A zero TID mask matches all IDs and preserves the original routing configuration. TID restrictions imposed by MAP_IDS still apply.

```systemverilog
axi4s_switch #(.NS(1),.NM(2),.DEPTH(4),.MULTICAST(1),
  .BASE('{8'h20,8'h20}), .MASK('{8'hf0,8'hf0}),
  .PORT_TID_BASE('{'{8'h40},'{8'h00}}),
  .PORT_TID_MASK('{'{8'hc0},'{8'h80}}),
  .PACKET_LOCK(2'b01), .BYPASS_PORTS(2'b01)) fabric ();
```

In this example, destinations 20h through 2Fh and IDs 40h through 7Fh reach both outputs. IDs 00h through 3Fh reach output one only. Other IDs and destinations have no route. Each accepted multicast beat retains a copy for each matched output and follows its existing backpressure and arbitration policy. Stream routing uses the original TID and TDEST before translation. Packet-locked ports match the same identifiers on continuation beats.

Use decode_port_route to recover the original input, TID and TDEST from the observed output values and check the full route, including the new TID mask. Use decode_port_id for ID translation alone.

See [Arm AMBA AXI-Stream, stream identification](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c?token=#page=27).

Runtime qualification remains NOT_RUN.
