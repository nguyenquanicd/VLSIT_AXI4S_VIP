module axi4s_item_test;
  timeunit 1ns; timeprecision 1ps;
  import axi4s_vip_pkg::*;
  initial begin
    axi4s_item item;
    item=new();
    if ({item.data, item.keep, item.last} !== 37'd63)
      $fatal(1,"Default request changed");
  end
endmodule
