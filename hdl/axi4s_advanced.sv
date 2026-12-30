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

// Simulation component. Both the pin adapter and the UVM stream converter
// use the same rules for byte positions and metadata boundaries.
package axi4s_packing_pkg;
  timeunit 1ns; timeprecision 1ps;
  class repacker #(int S=4,M=8,IW=8,TW=8,U=1,bit PER_BYTE=0,COMPACT=1);
    localparam int SU=PER_BYTE?S*U:U;
    localparam int MU=PER_BYTE?M*U:U;
    typedef struct packed {
      logic [7:0] data;
      logic keep,strb,last,empty;
      logic [IW-1:0] id;
      logic [TW-1:0] dest;
      logic [U-1:0] user;
    } lane_t;
    typedef struct packed {
      logic [M*8-1:0] data;
      logic [M-1:0] keep,strb;
      logic [IW-1:0] id;
      logic [TW-1:0] dest;
      logic [MU-1:0] user;
      logic last;
    } beat_t;
    lane_t pending[$];

    function bit push(input logic [S*8-1:0] data,input logic [S-1:0] keep,strb,
        input logic [IW-1:0] id,input logic [TW-1:0] dest,
        input logic [SU-1:0] user,input logic last);
      lane_t lane;
      int start;
      if($isunknown({keep,strb,id,dest,last}) || (strb & ~keep)!==0) return 0;
      start=pending.size();
      lane='0; lane.id=id; lane.dest=dest;
      for(int i=0;i<S;i++) begin
        if(COMPACT && !keep[i]) continue;
        lane.data=data[8*i+:8]; lane.keep=keep[i]; lane.strb=strb[i];
        lane.user=user[(PER_BYTE?i*U:0)+:U];
        pending.push_back(lane);
      end
      // Even a null-only beat may carry a packet terminator or beat USER.
      if(start==pending.size()) begin
        lane.empty=1; lane.user=PER_BYTE?'0:user[U-1:0];
        pending.push_back(lane);
      end
      pending[$].last=last;
      return 1;
    endfunction

    function bit pop(input bit flush,output beat_t beat);
      int n;
      lane_t first,lane;
      beat='0;
      if(!pending.size()) return 0;
      first=pending[0]; beat.id=first.id; beat.dest=first.dest;
      n=0;
      while(n<M && n<pending.size()) begin
        lane=pending[n];
        if(n && (lane.empty || lane.id!=first.id || lane.dest!=first.dest ||
                 (!PER_BYTE && lane.user!==first.user))) break;
        beat.data[8*n+:8]=lane.data;
        beat.keep[n]=lane.keep; beat.strb[n]=lane.strb;
        beat.user[(PER_BYTE?n*U:0)+:U]=lane.user;
        beat.last=lane.last; n++;
        if(lane.last || lane.empty) break;
      end
      if(!flush && n<M && n==pending.size() && !beat.last && !first.empty) return 0;
      repeat(n) void'(pending.pop_front());
      return 1;
    endfunction
  endclass
endpackage

module axi4s_width_adapter #(
    parameter int SDW=32,MDW=64,IW=8,TW=8,U=1,
    parameter bit PER_BYTE=0,COMPACT=1,
    parameter int CAPACITY=(SDW+MDW)/8,FLUSH_CYCLES=2
  )(
    input logic clk,rst_n,
    input logic s_valid,s_last,output logic s_ready,
    input logic [SDW-1:0] s_data,input logic [SDW/8-1:0] s_keep,s_strb,
    input logic [IW-1:0] s_id,input logic [TW-1:0] s_dest,
    input logic [(PER_BYTE?SDW/8:1)*U-1:0] s_user,
    output logic m_valid,m_last,input logic m_ready,
    output logic [MDW-1:0] m_data,output logic [MDW/8-1:0] m_keep,m_strb,
    output logic [IW-1:0] m_id,output logic [TW-1:0] m_dest,
    output logic [(PER_BYTE?MDW/8:1)*U-1:0] m_user,
    output logic malformed
  );
  timeunit 1ns; timeprecision 1ps;
  localparam int S=SDW/8,M=MDW/8;
  typedef axi4s_packing_pkg::repacker #(S,M,IW,TW,U,PER_BYTE,COMPACT) packing_t;
  packing_t packer_state=new();
  int unsigned age;
  initial if(SDW<8 || MDW<8 || SDW%8 || MDW%8 || IW<1 || TW<1 ||
             U<1 || CAPACITY<S || FLUSH_CYCLES<0) $fatal(1,"Invalid AXIS adapter geometry");

  always @(posedge clk or negedge rst_n) begin
    packing_t::beat_t next_beat;
    bit flush;
    if(rst_n!==1) begin
      packer_state.pending.delete(); age=0;
      s_ready<=0; m_valid<=0; malformed<=0;
      m_data<='0; m_keep<='0; m_strb<='0;
      m_id<='0; m_dest<='0; m_user<='0; m_last<=0;
    end else begin
      if(s_ready===1 && s_valid===1) begin
        if(!packer_state.push(s_data,s_keep,s_strb,s_id,s_dest,s_user,s_last))
          malformed<=1;
      end
      if(m_valid!==1 || m_ready===1) begin
        flush=age>=FLUSH_CYCLES || packer_state.pending.size()>CAPACITY-S;
        if(packer_state.pop(flush,next_beat)) begin
          {m_data,m_keep,m_strb,m_id,m_dest,m_user,m_last}<=next_beat;
          m_valid<=1; age=0;
        end else begin
          m_valid<=0;
          if(packer_state.pending.size()) age++; else age=0;
        end
      end
      s_ready<=(packer_state.pending.size()<=CAPACITY-S);
    end
  end
endmodule
