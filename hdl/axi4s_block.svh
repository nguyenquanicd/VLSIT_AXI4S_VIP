// SPDX-License-Identifier: Apache-2.0


task automatic transfer_block(
  input int unsigned id, dest, user, gap,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status
);
  status=0; responses.delete();
  begin : execute_block
  if(!words.size() || id>255 || dest>255 || user>255 ||
     (masks.size() && words.size()!=masks.size())) begin status=1; return; end
  foreach(masks[i]) if((masks[i]>>8) || ((masks[i]>>4)&~masks[i])) begin status=1; return; end
  drv_tid=id; drv_tdest=dest; drv_tuser=user;
  foreach(words[i]) begin
    drv_tdata=words[i]; drv_tkeep=masks.size()?masks[i][3:0]:15;
    drv_tstrb=masks.size()?masks[i][7:4]:15;
    drv_tlast=i==words.size()-1; drv_tvalid=1;
    do sample_edge(); while(tready!==1);
    tick(); drv_tvalid=0;
    if(!drv_tlast) repeat(gap) tick();
  end
  end
endtask

// Capture from resolved bus inputs. The UVM driver supplies the watchdog.
task automatic capture_frame(
    output logic [31:0] words[$],
    output logic [31:0] responses[$],
    output int unsigned status);

  bit [15:0] key;
  status=0; words.delete(); responses.delete();
  sink_on=1; source_on=0; sink_ready=0;
  forever begin
    repeat(ready_delay) tick();
    sink_ready=1;
    do @(mon); while(mon.rst_n===1 && mon.tvalid!==1);
    if(mon.rst_n!==1) begin status=4; partial_packets.delete(); break; end
    if($isunknown({mon.tid,mon.tdest})) begin
      words.push_back(mon.tdata);
      responses.push_back({mon.tid,mon.tdest,mon.tuser,mon.tstrb,mon.tkeep});
      status=2; break;
    end
    key={mon.tid,mon.tdest};
    if(!partial_packets.exists(key)) partial_packets[key].status=0;
    partial_packets[key].data.push_back(mon.tdata);
    partial_packets[key].side.push_back({key,mon.tuser,mon.tstrb,mon.tkeep});
    if($isunknown({mon.tkeep,mon.tstrb,mon.tlast}) || (mon.tstrb & ~mon.tkeep)!==0)
      partial_packets[key].status=2;
    if(mon.tlast!==0) begin
      words=partial_packets[key].data;
      responses=partial_packets[key].side;
      status=partial_packets[key].status;
      partial_packets.delete(key);
      break;
    end
    tick(); sink_ready=0;
  end
  tick(); sink_ready=0;
endtask


// Multiple packet contexts may interleave. Each context must finish at TLAST.
task automatic routed_packet(input logic [31:0] data[$],sidebands[$],
    input bit last_flags[$],input int unsigned gaps[$],output int unsigned status);
  bit active[bit[15:0]];
  status=1;
  if(sink_on || !data.size() || sidebands.size()!=data.size() ||
     last_flags.size()!=data.size() || (gaps.size() && gaps.size()!=data.size())) return;
  foreach(sidebands[i]) begin
    if($isunknown(sidebands[i]) || (sidebands[i][7:4]&~sidebands[i][3:0])) return;
    if(last_flags[i]) active.delete(sidebands[i][31:16]);
    else active[sidebands[i][31:16]]=1;
  end
  if(active.num()) return;
  foreach(data[i]) begin
    if(gaps.size()) repeat(gaps[i]) tick();
    {drv_tid,drv_tdest,drv_tuser,drv_tstrb,drv_tkeep}=sidebands[i];
    drv_tdata=data[i]; drv_tlast=last_flags[i]; drv_tvalid=1;
    do sample_edge(); while(tready!==1);
    tick(); drv_tvalid=0;
  end
  status=0;
endtask


// Bounded sink observation in handshake order. Keep packet assembly separate.
task automatic capture_window(input bit ready_pattern[$],
    input int unsigned cycles,packet_limit,beat_limit,
    output logic [31:0] data[$],sidebands[$],output logic last_flags[$],
    output int unsigned accepted_at[$],output int unsigned elapsed,packets,stalled,
    output int unsigned status);
  data.delete(); sidebands.delete(); last_flags.delete(); accepted_at.delete();
  elapsed=0; packets=0; stalled=0; status=1;
  if(!sink_on || source_on || !cycles || !ready_pattern.size() ||
     partial_packets.num()) return;
  status=0;
  while(elapsed<cycles) begin
    if(rst_n!==1) begin status=4; break; end
    sink_ready=ready_pattern[elapsed%ready_pattern.size()];
    @(mon);
    if(mon.rst_n!==1) begin status=4; break; end
    elapsed++;
    if($isunknown(mon.tvalid) || mon.tready!==sink_ready) status=2;
    if(mon.tvalid===1 && mon.tready===0) stalled++;
    if(mon.tvalid===1 && mon.tready===1) begin
      accepted_at.push_back(elapsed-1);
      data.push_back(mon.tdata);
      sidebands.push_back({mon.tid,mon.tdest,mon.tuser,mon.tstrb,mon.tkeep});
      last_flags.push_back(mon.tlast);
      if(mon.tlast===1) packets++;
      if($isunknown({mon.tid,mon.tdest,mon.tlast,mon.tkeep,mon.tstrb}) ||
         (mon.tstrb & ~mon.tkeep)!==0) status=2;
      for(int lane=0;lane<4;lane++)
        if(mon.tstrb[lane]===1 && $isunknown(mon.tdata[lane*8+:8])) status=2;
    end
    tick();
    if((packet_limit && packets>=packet_limit) ||
       (beat_limit && data.size()>=beat_limit)) break;
  end
  sink_ready=0;
endtask
