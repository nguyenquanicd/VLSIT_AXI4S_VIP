interface axi4s_checker(
  input logic clk,
  input logic rst_n,
  input logic tvalid,
  input logic [31:0] tdata,
  input logic [3:0] tkeep,
  input logic [3:0] tstrb,
  input logic [7:0] tid,tdest,tuser,
  input logic tlast,
  input logic tready
);
  timeunit 1ns; timeprecision 1ps;
  a_axi4s_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    tvalid && !tready |=> tvalid && $stable({tdata,tkeep,tstrb,tid,tdest,tuser,tlast})) else $error(axi4s_chk_pkg::CHECK_ID);
  c_axi4s_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    tvalid && tready);
  a_axi4s_002: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
     (tvalid) |-> ((tstrb & ~tkeep)==0)) else $error(axi4s_chk_pkg::FAULT_ID);
   c_axi4s_fault_condition: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
     (tvalid));
  a_axi4s_metadata: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    tvalid |-> !$isunknown({tid,tdest,tlast,tkeep,tstrb}))
    else $error("AXI4S_UNKNOWN_METADATA");
endinterface
