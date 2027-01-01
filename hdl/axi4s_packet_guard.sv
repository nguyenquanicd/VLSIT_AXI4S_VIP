// SPDX-License-Identifier: Apache-2.0
module axi4s_packet_guard #(
    parameter int unsigned DW=64,IW=8,TW=8,UW=8,
    parameter int unsigned MAX_BEATS=16,
    parameter int unsigned MAX_GAP_CYCLES=0
) (
    input  logic clk,rst_n,
    input  logic s_valid,s_last,
    input  logic [DW-1:0] s_data,
    input  logic [DW/8-1:0] s_keep,
    input  logic [IW-1:0] s_id,
    input  logic [TW-1:0] s_dest,
    input  logic [UW-1:0] s_user,
    output wire s_ready,
    input  logic m_ready,
    output wire m_valid,m_last,
    output wire [DW-1:0] m_data,
    output wire [DW/8-1:0] m_keep,m_strb,
    output wire [IW-1:0] m_id,
    output wire [TW-1:0] m_dest,
    output wire [UW-1:0] m_user,
    output wire discarding,
    output logic [2:0] drop_flags,
    output longint unsigned dropped_packets
);
  timeunit 1ns; timeprecision 1ps;
  localparam int LANES=DW/8;
  typedef enum {COLLECT,FORWARD,DISCARD} state_t;
  typedef struct packed {
    logic last;
    logic [DW-1:0] data;
    logic [LANES-1:0] keep;
    logic [IW-1:0] id;
    logic [TW-1:0] dest;
    logic [UW-1:0] user;
  } beat_t;
  state_t state;
  beat_t packet_beats[MAX_BEATS];
  int unsigned stored_beats,read_index,idle_cycles;
  wire [LANES-1:0] next_keep=s_keep+LANES'(1);
  wire malformed=$isunknown({s_last,s_keep,s_id,s_dest}) ||
      (s_last===1'b1 ? (s_keep&next_keep)!=='0 : s_keep!=='1) ||
      (stored_beats!=0 &&
       {s_id,s_dest}!=={packet_beats[0].id,packet_beats[0].dest});
  wire too_long=stored_beats==MAX_BEATS-1 && s_last===1'b0;

  initial begin
    if(DW<8 || DW%8 || !IW || !TW || !UW || !MAX_BEATS)
      $fatal(1,"Invalid AXI stream packet guard dimensions");
  end

  assign s_ready=rst_n===1'b1 && state!=FORWARD;
  assign m_valid=rst_n===1'b1 && state==FORWARD;
  assign {m_last,m_data,m_keep,m_id,m_dest,m_user}=m_valid?packet_beats[read_index]:'0;
  assign m_strb=m_keep;
  assign discarding=rst_n===1'b1 && state==DISCARD;

  always_ff @(posedge clk or negedge rst_n) begin
    drop_flags<=0;
    if(rst_n!==1'b1) begin
      state<=COLLECT;
      stored_beats<=0;
      read_index<=0;
      idle_cycles<=0;
      dropped_packets<=0;
    end else case(state)
      COLLECT: begin
        if(s_valid===1'b1) begin
          idle_cycles<=0;
          if(malformed || too_long) begin
            stored_beats<=0;
            state<=s_last===1'b1 ? COLLECT : DISCARD;
            drop_flags<={1'b0,too_long,malformed};
            dropped_packets<=dropped_packets+1;
          end else begin
            packet_beats[stored_beats]<='{s_last,s_data,s_keep,s_id,s_dest,s_user};
            stored_beats<=stored_beats+1;
            if(s_last) begin
              read_index<=0;
              state<=FORWARD;
            end
          end
        end else if(stored_beats && MAX_GAP_CYCLES) begin
          if(idle_cycles==MAX_GAP_CYCLES-1) begin
            stored_beats<=0;
            idle_cycles<=0;
            state<=DISCARD;
            drop_flags<=3'b100;
            dropped_packets<=dropped_packets+1;
          end else idle_cycles<=idle_cycles+1;
        end
      end
      FORWARD: begin
        if(m_ready===1'b1) begin
          if(packet_beats[read_index].last) begin
            stored_beats<=0;
            state<=COLLECT;
          end else read_index<=read_index+1;
        end
      end
      DISCARD: begin
        if(s_valid===1'b1 && s_last===1'b1) state<=COLLECT;
      end
      default: state<=COLLECT;
    endcase
  end
endmodule
