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

  status=0; words.delete(); responses.delete();
  sink_on=1; sink_ready=0;
  forever begin
    repeat(ready_delay) tick();
    sink_ready=1;
    do sample_edge(); while(tvalid!==1);
    words.push_back(tdata);
    responses.push_back({tid,tdest,tuser,tstrb,tkeep});
    if((tstrb & ~tkeep)!==0 || $isunknown(tlast)) status=2;
    if(tlast===1) break;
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
