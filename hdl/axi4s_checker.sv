interface axi4s_checker(
  input logic clk,
  input logic rst_n,
  input logic tvalid,
  input logic [31:0] tdata,
  input logic [3:0] tkeep,
  input logic tlast,
  input logic tready
);
  timeunit 1ns; timeprecision 1ps;
  a_axi4s_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    tvalid && !tready |=> tvalid && $stable({tdata,tkeep,tlast})) else $error(axi4s_chk_pkg::CHECK_ID);
  c_axi4s_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    tvalid && tready);
endinterface
