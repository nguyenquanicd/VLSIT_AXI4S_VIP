# AXI4-Stream complete-packet admission

Place `axi4s_packet_guard` before each switch input that needs bounded packet admission under the Continuous_Packets profile. It buffers a complete packet and checks input TID, TDEST, TLAST and TKEEP before releasing any beats. A rejected packet leaves no prefix at the switch, so it cannot reserve an output's packet lock. The guard can also feed a single compatible sink directly.

The guard accepts only one packet at a time. It holds input READY low while forwarding an accepted packet and preserves output payload under backpressure. It forwards TDATA, TUSER and the original TKEEP, TID and TDEST unchanged. The input has no TSTRB. The output exposes a compatibility TSTRB equal to TKEEP for generic VIP ports.

| `drop_flags` bit | Reason |
| --- | --- |
| 0 | ID or destination changed within the packet, the accepted control or route contains an unknown bit, or the keep mask violates the continuous-packet layout. |
| 1 | The packet reached `MAX_BEATS` on a non-final beat. A packet ending exactly at the configured depth fits. |
| 2 | A partial packet waited `MAX_GAP_CYCLES` cycles without an accepted continuation. Zero disables this limit. |

A non-final beat must keep every lane. On the final beat, kept bytes form a contiguous low-lane prefix. `drop_flags` pulses at rejection and `dropped_packets` increments once per rejected packet. If the rejected beat does not carry a known TLAST, the guard accepts and discards input through the next known TLAST before collecting another packet. `discarding` exposes this state. Reset clears queued data, discard state and diagnostics. Multiple ingress guards operate independently, including while one ingress is discarding.

~~~systemverilog
axi4s_packet_guard #(
  .DW(64), .IW(8), .TW(8), .UW(8), .MAX_BEATS(32), .MAX_GAP_CYCLES(256)
) ingress_guard (
  .clk(clk), .rst_n(rst_n),
  .s_valid(src_valid), .s_ready(src_ready), .s_last(src_last),
  .s_data(src_data), .s_keep(src_keep), .s_id(src_id), .s_dest(src_dest), .s_user(src_user),
  .m_valid(port_valid), .m_ready(port_ready), .m_last(port_last),
  .m_data(port_data), .m_keep(port_keep), .m_strb(port_strb),
  .m_id(port_id), .m_dest(port_dest), .m_user(port_user),
  .discarding(port_discarding), .drop_flags(port_drop), .dropped_packets(port_drop_count)
);
~~~

Connect the guard output to a switch input and set the switch's `CONTINUOUS_PACKETS` parameter. The switch still applies its configured routing, multicast and output arbitration policies after admission. Size `MAX_BEATS` for the largest valid packet and set the optional gap limit according to the source's allowed idle intervals. Runtime qualification remains NOT_RUN.

[Arm AMBA AXI-Stream Protocol Specification, section 3.3, Continuous packets](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=38)
