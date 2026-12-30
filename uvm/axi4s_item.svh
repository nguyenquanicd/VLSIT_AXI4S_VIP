class axi4s_item extends uvm_sequence_item;
  `uvm_object_utils(axi4s_item)
  rand bit [31:0] data;
  rand bit [3:0] keep;
  rand bit last;
  logic [31:0] result;
  bit aborted;
  bit extended_mode;
  bit capture;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_id = 0;
  int unsigned opt_dest = 0;
  int unsigned opt_user = 0;
  int unsigned opt_gap = 0;
  function new(string name="axi4s_item");
    super.new(name);
    data=1; keep=15; last=1;
  endfunction
endclass

class axi4s_sample extends uvm_sequence_item;
  `uvm_object_utils(axi4s_sample)
  logic tvalid;
  logic [31:0] tdata;
  logic [3:0] tkeep;
  logic tlast;
  logic tready;
  logic [3:0] tstrb;
  logic [7:0] tid;
  logic [7:0] tdest;
  logic [7:0] tuser;
  time stamp;
  function new(string name="axi4s_sample"); super.new(name); endfunction
endclass
