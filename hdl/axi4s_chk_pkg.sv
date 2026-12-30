`include "axi4s_defines.svh"
package axi4s_chk_pkg;
  timeunit 1ns; timeprecision 1ps;
  localparam string CHECK_ID = `AXI4S_VIP_CHECK_ID;
  localparam string FAULT_ID="AXI4S_ILLEGAL_STROBE";
endpackage
