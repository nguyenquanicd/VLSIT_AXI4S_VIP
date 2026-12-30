class axi4s_cfg extends uvm_object;
  `uvm_object_utils(axi4s_cfg)
  virtual axi4s_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  bit sink_mode=0;
  int unsigned max_cycles=200000;
  function new(string name="axi4s_cfg"); super.new(name); endfunction
endclass
