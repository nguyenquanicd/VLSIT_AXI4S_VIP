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

  // Opt-in checks use the actual instance widths.
  bit strict_pins=0;
  function automatic bit selected_bytes_known(input logic [DW-1:0] value,
                                               input logic [DW/8-1:0] lanes);
    for(int k=0;k<DW/8;k++)
      if(lanes[k] && $isunknown(value[k*8+:8])) return 0;
    return 1;
  endfunction
  a_wide_control: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1'b1) |-> (!$isunknown({tvalid,tready})));
  c_wide_control: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1'b1));
  a_wide_bytes: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (tvalid) |-> (!$isunknown({tkeep,tstrb,tlast,tid,tdest,tuser}) && !(|(tstrb & ~tkeep)) && selected_bytes_known(tdata,tstrb)));
  c_wide_bytes: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (tvalid));
  a_wide_hold: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (tvalid && !tready) |=> (tvalid && $stable({tdata,tkeep,tstrb,tlast,tid,tdest,tuser})));
  c_wide_hold: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (tvalid && !tready));
endinterface

// Simulation component. Both the pin adapter and the UVM stream converter
// use the same rules for byte positions and metadata boundaries.
package axi4s_packing_pkg;
  timeunit 1ns; timeprecision 1ps;
  typedef struct packed {
    bit keep,strb,last,id,dest,user;
  } sideband_presence_t;

  class repacker #(int S=4,M=8,IW=8,TW=8,U=1,
      bit PER_BYTE=0,COMPACT=1,DROP_NULL=0,FOLD_LAST=0,PRESERVE_BEATS=0,int OUTPUT_USER_BITS=U,
      sideband_presence_t INPUT_PRESENT='1,int unsigned NO_LAST_PERIOD=1,bit METADATA_ONLY=0,
      bit POSITION_AS_DATA=0,bit [7:0] POSITION_FILL=8'h00,bit OUTPUT_NO_KEEP=0);
    localparam int SU=U>0?(PER_BYTE?S:1)*U:1;
    localparam int MU=OUTPUT_USER_BITS>0?(PER_BYTE?M:1)*OUTPUT_USER_BITS:1;
    localparam int INPUT_FIELD=U>0?U:1;
    localparam int OUTPUT_FIELD=OUTPUT_USER_BITS>0?OUTPUT_USER_BITS:1;
    typedef struct packed {
      logic [7:0] data;
      logic keep,strb,last,empty,end_of_beat;
      logic [IW-1:0] id;
      logic [TW-1:0] dest;
      logic [INPUT_FIELD-1:0] user;
    } lane_t;
    typedef struct packed {
      logic [M*8-1:0] data;
      logic [M-1:0] keep,strb;
      logic [IW-1:0] id;
      logic [TW-1:0] dest;
      logic [MU-1:0] user;
      logic last;
    } beat_t;
    typedef bit [IW+TW-1:0] route_t;
    lane_t pending[$];
    local int unsigned packet_beats[route_t];
    bit output_error;

    function void reset();
      pending.delete();
      packet_beats.delete(); output_error=0;
    endfunction

    function bit push(input logic [S*8-1:0] data,input logic [S-1:0] keep,strb,
        input logic [IW-1:0] id,input logic [TW-1:0] dest,
        input logic [SU-1:0] user,input logic last);
      lane_t lane;
      logic [INPUT_FIELD-1:0] beat_user;
      int start;
      if(!INPUT_PRESENT.keep) keep='1;
      if(METADATA_ONLY) data='0;
      if(METADATA_ONLY || !INPUT_PRESENT.strb) strb=keep;
      if(!INPUT_PRESENT.id) id='0;
      if(!INPUT_PRESENT.dest) dest='0;
      if(!INPUT_PRESENT.user) user='0;
      if(!INPUT_PRESENT.last) last=NO_LAST_PERIOD==1;
      if(output_error) return 0;
      if($isunknown({keep,strb,id,dest,last}) || (strb & ~keep)!==0) begin
        if(OUTPUT_NO_KEEP) output_error=1;
        return 0;
      end
      if(!INPUT_PRESENT.last && NO_LAST_PERIOD>1) begin
        route_t route;
        int unsigned count;
        route={id,dest};
        count=packet_beats.exists(route)?packet_beats[route]:0;
        last=count==NO_LAST_PERIOD-1;
        if(last) packet_beats.delete(route);
        else packet_beats[route]=count+1;
      end
      start=pending.size();
      lane='0; lane.id=id; lane.dest=dest;
      beat_user=U>0?user[INPUT_FIELD-1:0]:'0;
      for(int i=0;i<S;i++) begin
        if((COMPACT || OUTPUT_NO_KEEP) && !keep[i]) continue;
        lane.data=data[8*i+:8]; lane.keep=keep[i]; lane.strb=strb[i];
        lane.user=PER_BYTE && U>0?user[i*U+:INPUT_FIELD]:beat_user;
        pending.push_back(lane);
      end
      // Even a null-only beat may carry a packet terminator or beat USER.
      if(start==pending.size()) begin
        // A separate terminal beat is essential if the prior group is
        // gone, empty, already closed or has incompatible metadata.
        if((DROP_NULL || OUTPUT_NO_KEEP) && !PRESERVE_BEATS && !last) return 1;
        if((FOLD_LAST || OUTPUT_NO_KEEP) && !PRESERVE_BEATS && last && start>0) begin
          if(!pending[$].empty && !pending[$].last && pending[$].id==id &&
             pending[$].dest==dest && (PER_BYTE || pending[$].user===beat_user)) begin
            pending[$].last=1;
            return 1;
          end
        end
        lane.empty=1; lane.user=PER_BYTE?'0:beat_user;
        pending.push_back(lane);
      end
      pending[$].last=last;
      pending[$].end_of_beat=PRESERVE_BEATS;
      return 1;
    endfunction

    function bit pop(input bit flush,output beat_t beat,input bit end_of_stream=0);
      int n;
      lane_t first,lane;
      beat='0;
      if(output_error || !pending.size()) return 0;
      first=pending[0]; beat.id=first.id; beat.dest=first.dest;
      n=0;
      while(n<M && n<pending.size()) begin
        lane=pending[n];
        if(n && (lane.empty || lane.id!=first.id || lane.dest!=first.dest ||
                 (!PER_BYTE && lane.user!==first.user))) break;
        if(POSITION_AS_DATA && lane.keep && !lane.strb) begin
          lane.data=POSITION_FILL;
          lane.strb=1;
        end
        beat.data[8*n+:8]=lane.data;
        beat.keep[n]=lane.keep; beat.strb[n]=lane.strb;
        if(OUTPUT_USER_BITS>0)
          beat.user[(PER_BYTE?n*OUTPUT_USER_BITS:0)+:OUTPUT_FIELD]=OUTPUT_FIELD'(lane.user);
        beat.last=lane.last; n++;
        if(lane.last || lane.empty || lane.end_of_beat) break;
      end
      if(OUTPUT_NO_KEEP) begin
        if(first.empty) begin output_error=1; return 0; end
        if(n<M) begin
          if(end_of_stream || n<pending.size() || beat.last || lane.end_of_beat)
            output_error=1;
          return 0;
        end
        // Keep the last full candidate so a later null-only TLAST can
        // terminate it without adding any payload bytes.
        if(!end_of_stream && (INPUT_PRESENT.last || NO_LAST_PERIOD!=0) &&
           n==pending.size() && !beat.last && !lane.end_of_beat) return 0;
      end else if(!flush && n<M && n==pending.size() && !beat.last &&
                  !first.empty && !lane.end_of_beat) return 0;
      repeat(n) void'(pending.pop_front());
      return 1;
    endfunction
  endclass
endpackage

module axi4s_width_adapter #(
    parameter int SDW=32,MDW=64,IW=8,TW=8,U=1,
    parameter bit PER_BYTE=0,COMPACT=1,
    parameter int CAPACITY=(SDW+MDW)/8,FLUSH_CYCLES=2,
    parameter bit DROP_NULL=0,FOLD_LAST=0,PRESERVE_BEATS=0,
    parameter int OUTPUT_USER_BITS=U,
    parameter axi4s_packing_pkg::sideband_presence_t INPUT_PRESENT='1,
    parameter int unsigned NO_LAST_PERIOD=1,
    parameter bit METADATA_ONLY=0,POSITION_AS_DATA=0,
    parameter bit [7:0] POSITION_FILL=8'h00,
    parameter bit OUTPUT_NO_KEEP=0
  )(
    input logic clk,rst_n,
    input logic s_valid,s_last,output logic s_ready,
    input logic [SDW-1:0] s_data,input logic [SDW/8-1:0] s_keep,s_strb,
    input logic [IW-1:0] s_id,input logic [TW-1:0] s_dest,
    input logic [(U>0?(PER_BYTE?SDW/8:1)*U:1)-1:0] s_user,
    output logic m_valid,m_last,input logic m_ready,
    output logic [MDW-1:0] m_data,output logic [MDW/8-1:0] m_keep,m_strb,
    output logic [IW-1:0] m_id,output logic [TW-1:0] m_dest,
    output logic [(OUTPUT_USER_BITS>0?(PER_BYTE?MDW/8:1)*OUTPUT_USER_BITS:1)-1:0] m_user,
    output logic malformed
  );
  timeunit 1ns; timeprecision 1ps;
  localparam int S=SDW/8,M=MDW/8;
  typedef axi4s_packing_pkg::repacker #(S,M,IW,TW,U,PER_BYTE,COMPACT,DROP_NULL,FOLD_LAST,
                                        PRESERVE_BEATS,OUTPUT_USER_BITS,INPUT_PRESENT,NO_LAST_PERIOD,
                                        METADATA_ONLY,POSITION_AS_DATA,POSITION_FILL,OUTPUT_NO_KEEP) packing_t;
  packing_t packer_state=new();
  int unsigned age;
  initial if(SDW<8 || MDW<8 || SDW%8 || MDW%8 || IW<1 || TW<1 ||
             U<0 || OUTPUT_USER_BITS<0 || (!PER_BYTE && U!=OUTPUT_USER_BITS) ||
             CAPACITY<S || (OUTPUT_NO_KEEP && CAPACITY<S+M) || FLUSH_CYCLES<0 ||
             (METADATA_ONLY && !INPUT_PRESENT.keep && S!=1))
    $fatal(1,"Invalid AXIS adapter geometry");

  always @(posedge clk or negedge rst_n) begin
    packing_t::beat_t next_beat;
    bit flush;
    if(rst_n!==1) begin
      packer_state.reset(); age=0;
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
      if(packer_state.output_error) malformed<=1;
      s_ready<=!packer_state.output_error && packer_state.pending.size()<=CAPACITY-S;
    end
  end
endmodule

// Simulation adapter. Repack in the input domain and cross complete beats.
// Either external reset invalidates both queues and any partial packet.
module axi4s_async_width_adapter #(
    parameter int SDW=32,MDW=64,IW=8,TW=8,U=1,
    parameter bit PER_BYTE=0,COMPACT=1,
    parameter int CAPACITY=(SDW+MDW)/8,FLUSH_CYCLES=2,
    parameter int DEPTH=8,SYNC_STAGES=2,
    parameter bit DROP_NULL=0,FOLD_LAST=0,PRESERVE_BEATS=0,
    parameter int OUTPUT_USER_BITS=U,
    parameter axi4s_packing_pkg::sideband_presence_t INPUT_PRESENT='1,
    parameter int unsigned NO_LAST_PERIOD=1,
    parameter bit METADATA_ONLY=0,POSITION_AS_DATA=0,
    parameter bit [7:0] POSITION_FILL=8'h00,
    parameter bit OUTPUT_NO_KEEP=0
  )(
    input logic s_clk,s_rst_n,m_clk,m_rst_n,
    input logic s_valid,s_last,output wire s_ready,
    input logic [SDW-1:0] s_data,input logic [SDW/8-1:0] s_keep,s_strb,
    input logic [IW-1:0] s_id,input logic [TW-1:0] s_dest,
    input logic [(U>0?(PER_BYTE?SDW/8:1)*U:1)-1:0] s_user,
    output wire m_valid,m_last,input logic m_ready,
    output wire [MDW-1:0] m_data,output wire [MDW/8-1:0] m_keep,m_strb,
    output wire [IW-1:0] m_id,output wire [TW-1:0] m_dest,
    output wire [(OUTPUT_USER_BITS>0?(PER_BYTE?MDW/8:1)*OUTPUT_USER_BITS:1)-1:0] m_user,
    output wire malformed,s_link_rst_n,m_link_rst_n
  );
  timeunit 1ns; timeprecision 1ps;
  localparam int A=DEPTH>=2?$clog2(DEPTH):1;
  localparam int STAGES=SYNC_STAGES>=2?SYNC_STAGES:2;
  localparam int MU=OUTPUT_USER_BITS>0?(PER_BYTE?MDW/8:1)*OUTPUT_USER_BITS:1;
  typedef struct packed {
    logic [MDW-1:0] data;
    logic [MDW/8-1:0] keep,strb;
    logic [IW-1:0] id;
    logic [TW-1:0] dest;
    logic [MU-1:0] user;
    logic last;
  } beat_t;
  beat_t fifo[DEPTH],incoming;
  wire reset_n=s_rst_n && m_rst_n;
  logic [STAGES-1:0] s_release='0,m_release='0;
  logic [A:0] wr,rd,wr_gray,rd_gray;
  logic [A:0] wr_seen[STAGES],rd_seen[STAGES];
  wire packed_valid,packed_ready,accept_input;
  initial if(DEPTH<2 || (DEPTH & (DEPTH-1)) || SYNC_STAGES<2)
    $fatal(1,"AXIS asynchronous FIFO geometry");

  always @(posedge s_clk or negedge reset_n)
    if(!reset_n) s_release<='0;
    else s_release<={s_release[STAGES-2:0],1'b1};
  always @(posedge m_clk or negedge reset_n)
    if(!reset_n) m_release<='0;
    else m_release<={m_release[STAGES-2:0],1'b1};
  assign s_link_rst_n=reset_n && s_release[STAGES-1];
  assign m_link_rst_n=reset_n && m_release[STAGES-1];
  assign s_ready=s_link_rst_n && accept_input;

  axi4s_width_adapter #(.SDW(SDW),.MDW(MDW),.IW(IW),.TW(TW),.U(U),
    .PER_BYTE(PER_BYTE),.COMPACT(COMPACT),.CAPACITY(CAPACITY),
    .FLUSH_CYCLES(FLUSH_CYCLES),.DROP_NULL(DROP_NULL),.FOLD_LAST(FOLD_LAST),
    .PRESERVE_BEATS(PRESERVE_BEATS),.OUTPUT_USER_BITS(OUTPUT_USER_BITS),
    .INPUT_PRESENT(INPUT_PRESENT),.NO_LAST_PERIOD(NO_LAST_PERIOD),.METADATA_ONLY(METADATA_ONLY),
    .POSITION_AS_DATA(POSITION_AS_DATA),.POSITION_FILL(POSITION_FILL),
    .OUTPUT_NO_KEEP(OUTPUT_NO_KEEP)) repack(
    .clk(s_clk),.rst_n(s_link_rst_n),.s_valid,.s_last,.s_ready(accept_input),
    .s_data,.s_keep,.s_strb,.s_id,.s_dest,.s_user,
    .m_valid(packed_valid),.m_ready(packed_ready),.m_last(incoming.last),
    .m_data(incoming.data),.m_keep(incoming.keep),.m_strb(incoming.strb),
    .m_id(incoming.id),.m_dest(incoming.dest),.m_user(incoming.user),.malformed);

  function automatic logic [A:0] gray(input logic [A:0] binary);
    return binary^(binary>>1);
  endfunction
  // Opposite wrap phase at the same index inverts the two high Gray bits.
  localparam logic [A:0] FULL_MASK={2'b11,{(A-1){1'b0}}};
  assign packed_ready=s_link_rst_n && (wr_gray!=(rd_seen[STAGES-1]^FULL_MASK));
  assign m_valid=m_link_rst_n && (rd_gray!=wr_seen[STAGES-1]);
  assign {m_data,m_keep,m_strb,m_id,m_dest,m_user,m_last}=
    m_valid?fifo[rd[A-1:0]]:'0;

  always @(posedge s_clk or negedge s_link_rst_n) begin
    if(!s_link_rst_n) begin
      wr<='0; wr_gray<='0;
      foreach(rd_seen[i]) rd_seen[i]<='0;
    end else begin
      rd_seen[0]<=rd_gray;
      for(int i=1;i<STAGES;i++) rd_seen[i]<=rd_seen[i-1];
      if(packed_valid===1 && packed_ready===1) begin
        fifo[wr[A-1:0]]<=incoming;
        wr<=wr+1'b1; wr_gray<=gray(wr+1'b1);
      end
    end
  end
  always @(posedge m_clk or negedge m_link_rst_n) begin
    if(!m_link_rst_n) begin
      rd<='0; rd_gray<='0;
      foreach(wr_seen[i]) wr_seen[i]<='0;
    end else begin
      wr_seen[0]<=wr_gray;
      for(int i=1;i<STAGES;i++) wr_seen[i]<=wr_seen[i-1];
      if(m_valid===1 && m_ready===1) begin
        rd<=rd+1'b1; rd_gray<=gray(rd+1'b1);
      end
    end
  end
endmodule

// Simulation switch. Each input owns a bounded FIFO. A head beat is
// retained until all matching outputs have taken their own copy.
module axi4s_switch #(
  parameter int NS=2,NM=1,DW=32,IW=8,TW=8,UW=8,DEPTH=4,
  parameter logic [TW-1:0] BASE[NM]='{default:'0},
  parameter logic [TW-1:0] MASK[NM]='{default:'0},
  parameter bit MULTICAST=0,
  parameter int MW=IW+$clog2(NS),
  parameter bit MAP_IDS=0,OUTPUT_BYPASS=0,
  parameter logic [IW-1:0] ID_FIRST[NS]='{default:'0},
  parameter logic [IW-1:0] ID_LAST[NS]='{default:'1},
  parameter logic [MW-1:0] ID_BASE[NS]='{default:'0},
  parameter logic [NS-1:0] CONNECT[NM]='{default:'1},
  parameter bit LOCAL_IDS=0,
  parameter logic [MW-1:0] PORT_BASE[NM][NS]='{default:'{default:'0}},
  parameter int unsigned WEIGHT[NM][NS]='{default:'{default:1}},
  parameter bit [NM-1:0] PACKET_LOCK='0,
  parameter bit [NM-1:0] BYPASS_PORTS={NM{OUTPUT_BYPASS}},
  parameter bit [NS-1:0] DEST_OVERRIDE[NM]='{default:'0},
  parameter logic [TW-1:0] PORT_DEST_BASE[NM][NS]='{default:'{default:'0}},
  parameter logic [TW-1:0] PORT_DEST_MASK[NM][NS]='{default:'{default:'0}},
  parameter logic [TW-1:0] PORT_DEST_XOR[NM][NS]='{default:'{default:'0}},
  parameter logic [IW-1:0] PORT_TID_BASE[NM][NS]='{default:'{default:'0}},
  parameter logic [IW-1:0] PORT_TID_MASK[NM][NS]='{default:'{default:'0}},
  parameter bit PER_BYTE_USER=0,
  parameter int unsigned INPUT_USER_BITS[NS]='{default:(DW>=8?UW/(DW/8):0)},
  parameter int unsigned OUTPUT_USER_BITS[NM]='{default:(DW>=8?UW/(DW/8):0)},
  parameter bit CONTINUOUS_PACKETS=0,
  parameter bit [NM-1:0] POSITION_AS_DATA_PORTS='0,
  parameter bit [7:0] PORT_POSITION_FILL[NM]='{default:8'h00}
)(
  input logic clk,rst_n,
  input logic [NS-1:0] s_valid,s_last,
  output wire [NS-1:0] s_ready,
  input logic [NS-1:0][DW-1:0] s_data,
  input logic [NS-1:0][DW/8-1:0] s_keep,s_strb,
  input logic [NS-1:0][IW-1:0] s_id,
  input logic [NS-1:0][TW-1:0] s_dest,
  input logic [NS-1:0][UW-1:0] s_user,
  output logic [NM-1:0] m_valid,m_last,
  input logic [NM-1:0] m_ready,
  output logic [NM-1:0][DW-1:0] m_data,
  output logic [NM-1:0][DW/8-1:0] m_keep,m_strb,
  output logic [NM-1:0][MW-1:0] m_id,
  output logic [NM-1:0][TW-1:0] m_dest,
  output logic [NM-1:0][UW-1:0] m_user,
  output logic [NS-1:0] malformed,unmapped,ambiguous
);
  timeunit 1ns; timeprecision 1ps;
  typedef struct packed {
    logic [DW-1:0] data;
    logic [DW/8-1:0] keep,strb;
    logic [IW-1:0] id;
    logic [TW-1:0] dest;
    logic [UW-1:0] user;
    logic last;
  } beat_t;
  localparam int LANES=DW/8;

  function automatic logic [UW-1:0] user_for_port(input int output_index,input_index,
      input logic [UW-1:0] original_user);
    int unsigned source_width,destination_width,common_width;
    logic [UW-1:0] port_user;
    if(!PER_BYTE_USER) return original_user;
    source_width=INPUT_USER_BITS[input_index];
    destination_width=OUTPUT_USER_BITS[output_index];
    common_width=source_width<destination_width?source_width:destination_width;
    port_user='0;
    for(int lane=0;lane<LANES;lane++)
      for(int b=0;b<common_width;b++)
        port_user[lane*destination_width+b]=original_user[lane*source_width+b];
    return port_user;
  endfunction

  // Widen before subtraction and addition so a translated interval
  // cannot wrap silently, including for IDs wider than a host integer.
  localparam int CALC_W=(IW>MW?IW:MW)+1;
  function automatic logic [CALC_W-1:0] translated(
      input int port_index,input logic [IW-1:0] tid);
    return CALC_W'(ID_BASE[port_index])+
           (CALC_W'(tid)-CALC_W'(ID_FIRST[port_index]));
  endfunction
  function automatic logic [MW-1:0] output_id(
      input int port_index,input logic [IW-1:0] tid);
    if(MAP_IDS) return MW'(translated(port_index,tid));
    return MW'({port_index,tid});
  endfunction
  function automatic bit decode_id(input logic [MW-1:0] observed_id,
      output int unsigned source_index,output logic [IW-1:0] original_id);
    source_index='1; original_id='x;
    if(LOCAL_IDS || $isunknown(observed_id)) return 0;
    if(!MAP_IDS) begin
      if((observed_id>>IW)>=NS) return 0;
      source_index=observed_id>>IW;
      original_id=IW'(observed_id);
      return 1;
    end
    for(int i=0;i<NS;i++) begin
      if(observed_id>=ID_BASE[i] &&
         CALC_W'(observed_id)<=translated(i,ID_LAST[i])) begin
        source_index=i;
        original_id=ID_FIRST[i]+IW'(observed_id-ID_BASE[i]);
        return 1;
      end
    end
    return 0;
  endfunction
  // Preserve the original TID until each multicast copy is granted.
  function automatic logic [CALC_W-1:0] port_id(input int j,i,input logic [IW-1:0] tid);
    if(!LOCAL_IDS) return CALC_W'(output_id(i,tid));
    return CALC_W'(PORT_BASE[j][i])+(CALC_W'(tid)-CALC_W'(ID_FIRST[i]));
  endfunction
  function automatic bit decode_port_id(input int j,input logic [MW-1:0] observed_id,
      output int unsigned source_index,output logic [IW-1:0] original_id);
    int unsigned idx;
    logic [IW-1:0] tid;
    source_index='1; original_id='x;
    if(j<0 || j>=NM || $isunknown(observed_id)) return 0;
    if(!LOCAL_IDS) begin
      if(!decode_id(observed_id,idx,tid)) return 0;
      if(!CONNECT[j][idx]) return 0;
      source_index=idx; original_id=tid;
      return 1;
    end
    for(int i=0;i<NS;i++) begin
      if(CONNECT[j][i] && observed_id>=PORT_BASE[j][i] &&
         CALC_W'(observed_id)<=port_id(j,i,ID_LAST[i])) begin
        source_index=i;
        original_id=ID_FIRST[i]+IW'(observed_id-PORT_BASE[j][i]);
        return 1;
      end
    end
    return 0;
  endfunction
  function automatic bit route_matches(input int j,i,input logic [TW-1:0] dest);
    logic [TW-1:0] mask,base;
    mask=DEST_OVERRIDE[j][i]?PORT_DEST_MASK[j][i]:MASK[j];
    base=DEST_OVERRIDE[j][i]?PORT_DEST_BASE[j][i]:BASE[j];
    return CONNECT[j][i] && ((dest & mask)==(base & mask));
  endfunction
  function automatic bit stream_route_matches(input int j,i,input logic [IW-1:0] tid,
                                               input logic [TW-1:0] dest);
    return route_matches(j,i,dest) &&
           ((tid & PORT_TID_MASK[j][i])==(PORT_TID_BASE[j][i] & PORT_TID_MASK[j][i]));
  endfunction

  function automatic bit decode_port_route(input int j,
      input logic [MW-1:0] observed_id,input logic [TW-1:0] observed_dest,
      output int unsigned source_index,output logic [IW-1:0] original_id,
      output logic [TW-1:0] original_dest);
    int unsigned source;
    logic [IW-1:0] tid;
    logic [TW-1:0] dest;
    source_index='1; original_id='x; original_dest='x;
    if($isunknown({j,observed_dest}) || !decode_port_id(j,observed_id,source,tid)) return 0;
    dest=observed_dest ^ PORT_DEST_XOR[j][source];
    if(!stream_route_matches(j,source,tid,dest)) return 0;
    source_index=source; original_id=tid; original_dest=dest;
    return 1;
  endfunction
  function automatic bit continuous_keep_valid(input logic [LANES-1:0] keep,input bit last);
    logic [LANES-1:0] incremented;
    if(!last) return &keep;
    incremented=keep+LANES'(1);
    return (keep & incremented)=='0;
  endfunction

  bit source_packet_open[NS];
  logic [IW-1:0] source_packet_id[NS];
  logic [TW-1:0] source_packet_dest[NS];
  int unsigned credit[NM];
  bit locked[NM];
  int unsigned locked_source[NM];
  logic [IW-1:0] locked_id[NM];
  logic [TW-1:0] locked_dest[NM];
  beat_t fifo[NS][DEPTH];
  bit [NM-1:0] owed[NS][DEPTH];
  int unsigned head[NS],tail[NS],used[NS],cursor[NM];
  initial begin
    if(NS<1 || NM<1 || DW<8 || DW%8 || IW<1 || TW<1 || UW<1 || DEPTH<1)
      $fatal(1,"Invalid stream switch geometry");
    if(MW<1 || (!MAP_IDS && MW<IW+$clog2(NS)))
      $fatal(1,"Output ID cannot encode all sources");
    if(LOCAL_IDS && !MAP_IDS) $fatal(1,"LOCAL_IDS requires MAP_IDS");
    if(PER_BYTE_USER && LANES>0) begin
      foreach(INPUT_USER_BITS[i])
        if($isunknown(INPUT_USER_BITS[i]) || INPUT_USER_BITS[i]>UW/LANES)
          $fatal(1,"Input %0d TUSER fields exceed UW",i);
      foreach(OUTPUT_USER_BITS[j])
        if($isunknown(OUTPUT_USER_BITS[j]) || OUTPUT_USER_BITS[j]>UW/LANES)
          $fatal(1,"Output %0d TUSER fields exceed UW",j);
    end
    for(int j=0;j<NM;j++) begin
      if($isunknown(CONNECT[j])) $fatal(1,"Unknown connectivity on output %0d",j);
      for(int i=0;i<NS;i++) if(CONNECT[j][i]) begin
        if(!WEIGHT[j][i]) $fatal(1,"Zero weight on route %0d to %0d",i,j);
        if(LOCAL_IDS) begin
          if($isunknown({ID_FIRST[i],ID_LAST[i],PORT_BASE[j][i]}) ||
             ID_FIRST[i]>ID_LAST[i] || (port_id(j,i,ID_LAST[i])>>MW)!=0)
            $fatal(1,"Invalid TID interval on route %0d to %0d",i,j);
          for(int k=0;k<i;k++) if(CONNECT[j][k] &&
             CALC_W'(PORT_BASE[j][i])<=port_id(j,k,ID_LAST[k]) &&
             CALC_W'(PORT_BASE[j][k])<=port_id(j,i,ID_LAST[i]))
            $fatal(1,"Overlapping TID intervals on output %0d",j);
        end
      end
    end
    if(MAP_IDS && !LOCAL_IDS) for(int i=0;i<NS;i++) begin
      if($isunknown({ID_FIRST[i],ID_LAST[i],ID_BASE[i]}) || ID_FIRST[i]>ID_LAST[i] ||
         (translated(i,ID_LAST[i])>>MW)!=0)
        $fatal(1,"Invalid stream ID range on input %0d",i);
      for(int k=0;k<i;k++) begin
        if(CALC_W'(ID_BASE[i])<=translated(k,ID_LAST[k]) &&
           CALC_W'(ID_BASE[k])<=translated(i,ID_LAST[i]))
          $fatal(1,"Stream ID ranges overlap on inputs %0d and %0d",i,k);
      end
    end
    for(int j=0;j<NM;j++) begin
      if($isunknown({BASE[j],MASK[j]})) $fatal(1,"Unknown stream switch mapping");
      for(int i=0;i<NS;i++) if(CONNECT[j][i]) begin
        if($isunknown({PORT_DEST_XOR[j][i],PORT_TID_BASE[j][i],PORT_TID_MASK[j][i]}) ||
           (DEST_OVERRIDE[j][i] && $isunknown({PORT_DEST_BASE[j][i],PORT_DEST_MASK[j][i]})))
          $fatal(1,"Unknown stream route mapping from input %0d to output %0d",i,j);
      end
    end
  end
  localparam bit COMPACT_FIFO=|BYPASS_PORTS;
  for(genvar i=0;i<NS;i++) assign s_ready[i]=rst_n && used[i]<DEPTH;

  always @(posedge clk or negedge rst_n) begin
    bit [NM-1:0] remaining[NS][DEPTH],targets;
    int slot,offset,retained,insert_at;
    bit push,pop;
    int src;
    int unsigned budget;
    if(rst_n!==1) begin
      malformed<='0; unmapped<='0; ambiguous<='0;
      m_valid<='0; m_last<='0; m_data<='0; m_keep<='0; m_strb<='0;
      m_id<='0; m_dest<='0; m_user<='0;
      foreach(cursor[j]) begin
        cursor[j]<=0; credit[j]<=0;
        locked[j]<=0; locked_source[j]<=0;
        locked_id[j]<='0; locked_dest[j]<='0;
      end
      foreach(used[i]) begin
        head[i]<=0; tail[i]<=0; used[i]<=0;
        source_packet_open[i]<=0; source_packet_id[i]<='0; source_packet_dest[i]<='0;
      end
    end else begin
      // Each output sees its own ordered subsequence of each input.
      // Clear a recipient bit only when that output accepts a copy.
      foreach(used[i]) for(int k=0;k<used[i];k++) begin
        slot=(head[i]+k)%DEPTH;
        remaining[i][slot]=owed[i][slot];
      end
      // Arbitrate only when a new beat may enter the output register.
      foreach(cursor[j]) if(!m_valid[j] || m_ready[j]===1) begin
        m_valid[j]<=0;
        for(int n=0;n<(locked[j]?1:NS);n++) begin
          bit eligible;
          beat_t delivered;
          src=locked[j]?locked_source[j]:(cursor[j]+n)%NS;
          eligible=0;
          offset=0;
          while(offset<used[src]) begin
            slot=(head[src]+offset)%DEPTH;
            eligible=remaining[src][slot][j] &&
                     (!locked[j] || (fifo[src][slot].id==locked_id[j] &&
                                     fifo[src][slot].dest==locked_dest[j]));
            if(eligible || !BYPASS_PORTS[j]) break;
            offset++;
          end
          if(!eligible) continue;
          delivered=fifo[src][slot];
          if(POSITION_AS_DATA_PORTS[j])
            for(int lane=0;lane<LANES;lane++) if(delivered.keep[lane] && !delivered.strb[lane]) begin
              delivered.data[8*lane+:8]=PORT_POSITION_FILL[j];
              delivered.strb[lane]=1;
            end
          m_data[j]<=delivered.data;
          m_keep[j]<=delivered.keep;
          m_strb[j]<=delivered.strb;
          m_id[j]<=MW'(port_id(j,src,delivered.id));
          m_dest[j]<=delivered.dest ^ PORT_DEST_XOR[j][src];
          m_user[j]<=user_for_port(j,src,delivered.user);
          m_last[j]<=delivered.last;
          m_valid[j]<=1;
          // The holding register owns the transferred copy until handshake.
          if((CONTINUOUS_PACKETS || PACKET_LOCK[j]) && !fifo[src][slot].last) begin
            locked[j]<=1; locked_source[j]<=src;
            locked_id[j]<=fifo[src][slot].id;
            locked_dest[j]<=fifo[src][slot].dest;
          end else begin
            locked[j]<=0;
            budget=(src==cursor[j] && credit[j]!=0) ? credit[j] : WEIGHT[j][src];
            if(budget>1) begin
              cursor[j]<=src;
              credit[j]<=budget-1;
            end else begin
              cursor[j]<=(src+1)%NS;
              credit[j]<=0;
            end
          end
          remaining[src][slot][j]=0;
          break;
        end
      end
      foreach(used[i]) begin
        pop=used[i]!=0 && !remaining[i][head[i]];
        insert_at=tail[i]; retained=0;
        if(COMPACT_FIFO) begin
          // Stable compaction removes fully delivered beats behind a
          // stalled head. All RHS reads precede the nonblocking updates.
          for(int k=0;k<used[i];k++) begin
            if(!remaining[i][k]) continue;
            if(retained!=k) fifo[i][retained]<=fifo[i][k];
            owed[i][retained]<=remaining[i][k];
            retained++;
          end
          insert_at=retained;
        end else begin
          if(pop) head[i]<=(head[i]+1)%DEPTH;
          else if(used[i]) owed[i][head[i]]<=remaining[i][head[i]];
        end
        push=0;
        if(s_valid[i]===1 && s_ready[i]===1) begin
          logic [LANES-1:0] strb;
          bit bad_packet;
          // TSTRB is omitted on a Continuous_Packets link.
          strb=CONTINUOUS_PACKETS?s_keep[i]:s_strb[i];
          bad_packet=CONTINUOUS_PACKETS &&
            (!continuous_keep_valid(s_keep[i],s_last[i]) ||
             (source_packet_open[i] &&
              {s_id[i],s_dest[i]}!={source_packet_id[i],source_packet_dest[i]}));
          if($isunknown({s_id[i],s_dest[i],s_last[i],s_keep[i],strb}) ||
             (strb&~s_keep[i])!==0 || bad_packet) malformed[i]<=1;
          else begin
            if(CONTINUOUS_PACKETS) begin
              source_packet_open[i]<=!s_last[i];
              source_packet_id[i]<=s_id[i];
              source_packet_dest[i]<=s_dest[i];
            end
            for(int j=0;j<NM;j++)
              targets[j]=stream_route_matches(j,i,s_id[i],s_dest[i]);
            if(!targets || (MAP_IDS &&
                 (s_id[i]<ID_FIRST[i] || s_id[i]>ID_LAST[i]))) unmapped[i]<=1;
            else if(!MULTICAST && !$onehot(targets)) ambiguous[i]<=1;
            else begin
              push=1;
              fifo[i][insert_at]<={s_data[i],s_keep[i],strb,s_id[i],
                                  s_dest[i],s_user[i],s_last[i]};
              owed[i][insert_at]<=targets;
              if(!COMPACT_FIFO) tail[i]<=(tail[i]+1)%DEPTH;
            end
          end
        end
        if(COMPACT_FIFO) used[i]<=retained+push;
        else case({push,pop})
          2'b10: used[i]<=used[i]+1;
          2'b01: used[i]<=used[i]-1;
          default: begin end
        endcase
      end
    end
  end
endmodule
