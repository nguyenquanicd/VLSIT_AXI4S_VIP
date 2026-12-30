// SPDX-License-Identifier: Apache-2.0
package axi4s_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    bit [63:0] address;
    logic [31:0] id_words[$],dest_words[$];
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface axi4s_responder_if #(parameter int DW=32,IW=8,TW=8,UW=8) (
  input logic clk,rst_n,
  input logic tvalid,tlast,input logic [DW-1:0] tdata,
  input logic [DW/8-1:0] tkeep,tstrb,input logic [IW-1:0] tid,input logic [TW-1:0] tdest,input logic [UW-1:0] tuser,output logic tready
);
  timeunit 1ns; timeprecision 1ps;
  import axi4s_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  bit continuous_ready=0;
  packet streams[bit [IW+TW-1:0]];
  bit [IW+TW-1:0] key;
  initial if(IW<1 || TW<1 || UW<1 || DW<8 || DW%8) $fatal(1,"Invalid AXIS width");

  task automatic idle();
    tready=0; streams.delete();
  endtask

  task automatic respond();
    packet q,r;
    if(!continuous_ready) begin
      next_reply(r);
      repeat(r.delay_cycles) @(negedge clk);
    end
    if(!continuous_ready || !tready) begin
      @(negedge clk); tready=1;
    end
    do @(posedge clk); while(tvalid!==1);
    key={tid,tdest};
    if(!streams.exists(key)) begin
      q=new(); q.id=tid; q.address=tdest;
      for(int j=0;j<IW;j+=32) q.id_words.push_back(tid>>j);
      for(int j=0;j<TW;j+=32) q.dest_words.push_back(tdest>>j);
      streams[key]=q;
    end
    q=streams[key]; q.count++;
    for(int k=0;k<DW/8;k+=32) begin
      q.mask.push_back(tkeep>>k); q.side.push_back(tstrb>>k);
    end for(int k=0;k<UW;k+=32) q.side.push_back(tuser>>k);
    for(int i=0;i<DW/8;i++) if(tkeep[i]) q.data.push_back(tdata[i*8+:8]);
    if(tlast) begin requests.put(q); streams.delete(key); end
    if(!continuous_ready) begin @(negedge clk); tready=0; end
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
    end
  endtask
endinterface
