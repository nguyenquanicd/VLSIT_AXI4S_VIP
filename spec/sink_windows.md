# Bounded sink windows

Set sink_mode before starting the active 32-bit agent. The capture_window command selects capture automatically. For direct use start on a falling edge with sink_on set and source_on clear. The nonempty ready_pattern repeats from index zero every window, including during idle cycles. It replaces ready_delay for this call.

Capture stops at cycles (required), beat_limit or packet_limit, whichever comes first. Zero disables either optional limit. Each accepted TLAST counts once, even with no kept bytes. The sink returns TREADY low at exit. Allow the driver watchdog additional cycles for startup and release.

Data, sidebands, last_flags and zero-based accepted_at follow handshake order across all routes. Sidebands contain TID, TDEST, TUSER, TSTRB and TKEEP from high to low. Elapsed counts sampled cycles and stalled counts valid cycles with ready low. A window may end mid-packet. Concatenate windows in the consumer for reassembly. A window refuses to consume a partially buffered capture_frame stream.

Status 0 indicates a normal stop including an empty window. Status 1 denotes invalid arguments, role or pending assembly. Status 2 flags handshake, qualifier or active data unknowns, illegal strobes or a resolved ready mismatch. Status 4 indicates reset. Discard results on driver abort.

~~~systemverilog
  import axi4s_vip_pkg::*;
  task automatic example(axi4s_agent agent);
    axi4s_capture_window_seq s=new();
    s.command.p_ready_pattern='{1,1,0,1,0};
    s.command.p_cycles=128;
    s.command.p_packet_limit=3;
    s.command.p_beat_limit=32;
    s.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.
