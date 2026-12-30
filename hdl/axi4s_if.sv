// SPDX-License-Identifier: Apache-2.0
interface axi4s_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  wire tvalid;
  logic drv_tvalid;
  wire [31:0] tdata;
  logic [31:0] drv_tdata;
  wire [3:0] tkeep;
  logic [3:0] drv_tkeep;
  wire tlast;
  logic drv_tlast;
  wire tready;
  bit sink_on, sink_ready, source_on;
  int unsigned ready_delay=0;
  wire [3:0] tstrb;
  logic [3:0] drv_tstrb;
  wire [7:0] tid;
  logic [7:0] drv_tid;
  wire [7:0] tdest;
  logic [7:0] drv_tdest;
  wire [7:0] tuser;
  logic [7:0] drv_tuser;
  assign tdata=source_on?drv_tdata:'z;
  assign tvalid=source_on?drv_tvalid:'z;
  assign tlast=source_on?drv_tlast:'z;
  assign tkeep=source_on?drv_tkeep:'z;
  assign tstrb=source_on?drv_tstrb:'z;
  assign tdest=source_on?drv_tdest:'z;
  assign tuser=source_on?drv_tuser:'z;
  assign tid=source_on?drv_tid:'z;
  assign tready=sink_on?sink_ready:1'bz;
  modport peer(input tstrb, tid, tdest, tuser, tvalid, tdata, tkeep, tlast, output tready);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  typedef struct {
    logic [31:0] data[$],side[$];
    int unsigned status;
  } partial_packet_t;
  partial_packet_t partial_packets[bit[15:0]];
  always @(negedge rst_n) partial_packets.delete();

  task automatic idle();
    partial_packets.delete();
    sink_ready=0;
    if(sink_on) return;
    source_on=1;
    drv_tstrb='0; drv_tid='0; drv_tdest='0; drv_tuser='0;
    drv_tvalid='0; drv_tdata='0; drv_tkeep='0; drv_tlast='0; 
  endtask
  task automatic transfer(
    input bit [31:0] data,
    input bit [3:0] keep,
    input bit last,
    output logic [31:0] result);
    result='0;
    drv_tstrb=keep; drv_tid=0; drv_tuser=0; drv_tdest=0; drv_tdata=data; drv_tkeep=keep; drv_tlast=last; drv_tvalid=1;
    do sample_edge(); while(tready!==1);
    tick(); drv_tvalid=0;
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, tstrb, tid, tdest, tuser, tvalid, tdata, tkeep, tlast, tready;
  endclocking
  axi4s_checker u_checker (.*);
  `include "axi4s_block.svh"
endinterface
