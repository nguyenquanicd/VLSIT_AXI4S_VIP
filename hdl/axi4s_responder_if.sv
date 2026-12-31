// SPDX-License-Identifier: Apache-2.0
package axi4s_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    longint unsigned ticket;
    int unsigned epoch;
    bit needs_reply;
    // ticket identifies a delivery. frame_id spans all deliveries up to TLAST.
    longint unsigned frame_id,beat_offset,byte_offset;
    bit credit_required;
    logic last_sample;
    bit [63:0] address;
    logic [31:0] id_words[$],dest_words[$];
    logic byte_strobe[$];
    int unsigned byte_beat[$],byte_lane[$],user_bits_per_byte;
    logic [31:0] byte_user[$];
    function automatic bit user_of_byte(input int unsigned index,
                                         output logic [31:0] chunks[$]);
      int unsigned stride;
      chunks.delete();
      if(!user_bits_per_byte || index>=data.size()) return 0;
      stride=(user_bits_per_byte-1)/32+1;
      if(byte_user.size()<(index+1)*stride) return 0;
      for(int j=0;j<stride;j++) chunks.push_back(byte_user[index*stride+j]);
      return 1;
    endfunction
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
  clocking monitor_cb @(posedge clk);
    default input #1step;
    input rst_n,tvalid,tready,tdata,tkeep,tstrb,tlast,tid,tdest,tuser;
  endclocking
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  typedef bit [IW+TW-1:0] policy_key_t;
  packet by_key[policy_key_t][$];
  function automatic void post_key(input policy_key_t k,input packet response);
    packet snapshot;
    if(response==null) $fatal(1,"Null response policy");
    snapshot=new response;
    by_key[k].push_back(snapshot);
  endfunction
  function automatic bit take_key(input policy_key_t k,output packet response);
    if(!by_key.exists(k)) return 0;
    response=by_key[k].pop_front();
    if(!by_key[k].size()) by_key.delete(k);
    return 1;
  endfunction
  bit flush_on_reset=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  bit continuous_ready=0,route_delays=0;
  bit per_byte_user=0;
  // Zero selects whole packets and unlimited deliveries respectively.
  int unsigned segment_beats=0,credit_limit=0;
  longint unsigned next_frame=1,credit_stalls=0;
  packet unacknowledged[longint unsigned];

  function automatic int unsigned outstanding_deliveries();
    return unacknowledged.num();
  endfunction

  function automatic bit acknowledge(input packet p);
    if(p==null || rst_n!==1) return 0;
    if(p.epoch!=reset_epoch || !unacknowledged.exists(p.ticket)) return 0;
    if(unacknowledged[p.ticket]!=p) return 0;
    unacknowledged.delete(p.ticket);
    return 1;
  endfunction

  // Only one producer publishes, at most one segment per accepted beat.
  // While full, allow a return at each falling edge before the next sample.
  task automatic wait_credit();
    while(credit_limit && unacknowledged.num()>=credit_limit) begin
      @(negedge clk);
      if(unacknowledged.num()<credit_limit) begin
        if(continuous_ready) tready=1;
        break;
      end
      tready=0; credit_stalls++;
    end
  endtask
  packet streams[bit [IW+TW-1:0]];
  bit [IW+TW-1:0] key;
  initial if(IW<1 || TW<1 || UW<1 || DW<8 || DW%8) $fatal(1,"Invalid AXIS width");

  task automatic idle();
    tready=0; streams.delete(); unacknowledged.delete();
  endtask

  task automatic respond();
    packet q,r,tail;
    wait_credit();
    if(!continuous_ready) begin
      if(route_delays) begin
        do @(negedge clk); while(tvalid!==1);
        if($isunknown({tid,tdest}) || !take_key({tid,tdest},r)) next_reply(r);
      end else next_reply(r);
      repeat(r.delay_cycles) @(negedge clk);
    end
    if(!continuous_ready || !tready) begin
      @(negedge clk); tready=1;
    end
    do @(posedge clk); while(tvalid!==1);
    if($isunknown({tid,tdest})) begin
      q=new(); q.code=2; q.count=1;
      q.frame_id=next_frame++; q.last_sample=tlast;
      notify_request(q);
      if(!continuous_ready) begin @(negedge clk); tready=0; end
      return;
    end
    key={tid,tdest};
    if(!streams.exists(key)) begin
      q=new(); q.id=tid; q.address=tdest; q.frame_id=next_frame++;
      if(per_byte_user && UW%(DW/8)) $fatal(1,"TUSER must divide into equal lane fields");
      q.user_bits_per_byte=per_byte_user?UW/(DW/8):UW;
      for(int j=0;j<IW;j+=32) q.id_words.push_back(tid>>j);
      for(int j=0;j<TW;j+=32) q.dest_words.push_back(tdest>>j);
      streams[key]=q;
    end
    q=streams[key]; q.count++;
    for(int k=0;k<DW/8;k+=32) begin
      q.mask.push_back(tkeep>>k); q.side.push_back(tstrb>>k);
    end for(int k=0;k<UW;k+=32) q.side.push_back(tuser>>k);
    for(int i=0;i<DW/8;i++) if(tkeep[i]) begin
      int first;
      first=q.user_bits_per_byte==UW?0:i*q.user_bits_per_byte;
      q.data.push_back(tdata[i*8+:8]);
      q.byte_strobe.push_back(tstrb[i]);
      q.byte_beat.push_back(q.count-1);
      q.byte_lane.push_back(i);
      for(int j=0;j<q.user_bits_per_byte;j+=32) begin
        logic [31:0] part;
        part=0;
        for(int k=0;k<32 && j+k<q.user_bits_per_byte;k++) part[k]=tuser[first+j+k];
        q.byte_user.push_back(part);
      end
    end
    if($isunknown({tlast,tkeep,tstrb}) || (tstrb & ~tkeep)!==0) q.code=2;
    q.last_sample=tlast;
    if(tlast!==0) begin
      notify_request(q); streams.delete(key);
    end else if(segment_beats && q.count>=segment_beats) begin
      // Carry only routing, offsets and accumulated error status forward.
      tail=new(); tail.frame_id=q.frame_id; tail.code=q.code;
      tail.beat_offset=q.beat_offset+q.count;
      tail.byte_offset=q.byte_offset+q.data.size();
      tail.id=q.id; tail.address=q.address;
      tail.id_words=q.id_words; tail.dest_words=q.dest_words;
      tail.user_bits_per_byte=q.user_bits_per_byte;
      streams[key]=tail;
      notify_request(q);
    end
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
      if(flush_on_reset) discard_queued();
    end
  endtask

  longint unsigned last_ticket=0;
  task automatic notify_request(input packet q,input bit reactive=0);
    packet snapshot;
    last_ticket++;
    q.ticket=last_ticket; q.epoch=reset_epoch;
    q.needs_reply=reactive;
    q.credit_required=credit_limit!=0;
    snapshot=new q;
    if(snapshot.credit_required) unacknowledged[snapshot.ticket]=snapshot;

    requests.put(snapshot);
  endtask
  function automatic void discard_queued();
    packet old;
    by_key.delete();
    while(requests.try_get(old)) begin end
    while(replies.try_get(old)) begin end

  endfunction
endinterface
