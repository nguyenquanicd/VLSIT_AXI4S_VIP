// SPDX-License-Identifier: Apache-2.0

interface axi4s_wide_source_if #(parameter int DW=64,IW=8,TW=8,UW=8)(input logic clk,rst_n,tready);
  timeunit 1ns; timeprecision 1ps;
  logic [DW-1:0] tdata;
  logic [DW/8-1:0] tkeep,tstrb;
  logic [IW-1:0] tid; logic [TW-1:0] tdest; logic [UW-1:0] tuser;
  logic tvalid=0,tlast;
  initial if(DW%8 || DW<8) $fatal(1,"AXIS requires whole bytes");
  clocking monitor_cb @(posedge clk);
    default input #1step;
    input rst_n,tvalid,tready,tdata,tkeep,tstrb,tlast,tid,tdest,tuser;
  endclocking
  task automatic beat(input logic [DW-1:0] d,input logic [DW/8-1:0] keep,strb,
      input bit last,input bit [IW-1:0] id,input bit [TW-1:0] dest,input bit [UW-1:0] user,output bit accepted);
    accepted=0;
    if((strb & ~keep)!==0) return;
    @(negedge clk); if(!rst_n) return;
    tdata=d; tkeep=keep; tstrb=strb; tlast=last; tid=id; tdest=dest; tuser=user; tvalid=1;
    do @(posedge clk); while(rst_n===1 && tready!==1);
    accepted=rst_n===1;
    @(negedge clk); tvalid=0;
  endtask
  task automatic send_bytes(input logic [7:0] payload[$],input bit [IW-1:0] id,input bit [TW-1:0] dest,input bit [UW-1:0] user,
                            output bit ok);
    logic [DW-1:0] v; logic [DW/8-1:0] mask; int i;
    i=0;
    do begin
      mask=0; v=0;
      for(int j=0;j<DW/8 && i<payload.size();j++) begin
        v[j*8+:8]=payload[i++]; mask[j]=1;
      end
      beat(v,mask,mask,i==payload.size(),id,dest,user,ok);
      if(!ok) return;
    end while(i<payload.size());
  endtask
// One beat per clock under continuous ready, stable during backpressure.
  typedef struct packed {
    logic [DW-1:0] data;
    logic [DW/8-1:0] keep,strb;
    logic [IW-1:0] id;
    logic [TW-1:0] dest;
    logic [UW-1:0] user;
    bit last;
  } stream_beat_t;
  task automatic send_stream(input stream_beat_t beats[$],output int unsigned accepted);
    accepted=0;
    foreach(beats[i]) if((beats[i].strb & ~beats[i].keep)!==0) return;
    @(negedge clk);
    foreach(beats[i]) begin
      if(rst_n!==1) break;
      {tdata,tkeep,tstrb,tid,tdest,tuser,tlast}=beats[i];
      tvalid=1;
      do @(posedge clk); while(tready!==1 && rst_n===1);
      if(rst_n!==1) break;
      accepted++; @(negedge clk);
    end
    tvalid=0;
  endtask
endinterface
