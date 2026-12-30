class axi4s_st_test_base;
  static function void check_defaults();
    axi4s_item item=new();
    if (!axi4s_counterpart::matches(item)) $fatal(1,"Default request changed");
  endfunction
endclass
