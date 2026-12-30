// SPDX-License-Identifier: Apache-2.0
interface axi4s_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic tvalid;
  logic [31:0] tdata;
  logic [3:0] tkeep;
  logic tlast;
  wire tready;
  modport peer(input tvalid, tdata, tkeep, tlast, output tready);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  task automatic idle();
    tvalid='0; tdata='0; tkeep='0; tlast='0; 
  endtask
  task automatic transfer(
    input bit [31:0] data,
    input bit [3:0] keep,
    input bit last,
    output logic [31:0] result);
    result='0;
    tdata=data; tkeep=keep; tlast=last; tvalid=1;
    do sample_edge(); while(tready!==1);
    tick(); tvalid=0;
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, tvalid, tdata, tkeep, tlast, tready;
  endclocking
  axi4s_checker u_checker (.*);
endinterface
