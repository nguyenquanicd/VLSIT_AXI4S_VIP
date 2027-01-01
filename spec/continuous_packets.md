# AXI4-Stream Continuous_Packets switch profile

Set `CONTINUOUS_PACKETS=1` on `axi4s_switch` to declare the profile for all input and output ports. Use the real TLAST signal and leave TSTRB disconnected on these links. The switch derives its generic TSTRB representation from TKEEP. A non-final beat must keep every byte. On a final beat, any null lanes must follow all kept lanes.

The receiver checks that successive accepted beats on an input keep the same TID and TDEST until TLAST. Each output arbitrates at packet boundaries. Once its holding register loads the first beat, it retains the packet's input and route until it loads TLAST. An output stalled on TLAST cannot load the next packet until the final beat is accepted. Multicast outputs lock independently, and bypass does not let a different packet enter a locked output.

The switch drops a malformed accepted beat and raises the input's sticky `malformed` flag. If a legal prefix already opened a packet, resume with a well-formed continuation on that route or reset the link to discard the incomplete packet. Reset clears the input route state and output locks.

For bounded ingress admission before any output can lock, place an [AXI4-Stream packet guard](packet_guard.md) on the input. It buffers the entire packet and isolates malformed, oversized or incomplete packets upstream of the switch.

Use the existing AXI4-Stream monitor or responder by wiring its generic TSTRB representation to TKEEP. The default switch configuration continues to allow transfer interleaving.

See [Arm AMBA AXI-Stream §3.3](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=38).

Runtime qualification remains NOT_RUN.
