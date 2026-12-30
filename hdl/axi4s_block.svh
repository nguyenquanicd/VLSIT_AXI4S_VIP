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
