// SPDX-License-Identifier: Apache-2.0
class axi4s_block_seq extends uvm_sequence #(axi4s_item);
  `uvm_object_utils(axi4s_block_seq)
  axi4s_cfg cfg;
  axi4s_item last_item;
  rand int unsigned count;
  rand bit [31:0] payload[];
  constraint shape { payload.size()==count; }
  bit prepared;

  rand bit [7:0] stream_id,dest,user_bits;
  rand int unsigned gap;
  rand bit [3:0] keep[],strobe[];
  constraint legal {
    count inside {[1:256]}; gap inside {[0:64]}; keep.size()==count; strobe.size()==count;
    foreach(keep[i]) (strobe[i]&~keep[i])==0;
  }

  function new(string name="axi4s_block_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  virtual function void configure_item(axi4s_item q);
    q.opt_id=stream_id; q.opt_dest=dest; q.opt_user=user_bits; q.opt_gap=gap;
    foreach(keep[k]) q.masks.push_back({strobe[k],keep[k]});
  endfunction
  virtual task body();
    axi4s_item q;
    if(!uvm_config_db #(axi4s_cfg)::get(get_sequencer(),"","cfg",cfg))
      `uvm_fatal("AXI4S_SEQ","Missing sequencer configuration")
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("AXI4S_SEQ","Inconsistent constraints")
    end
    prepared=0;
    q=axi4s_item::type_id::create("block");
    start_item(q);
    q.extended_mode=1;
    foreach(payload[k]) q.words.push_back(payload[k]);
    configure_item(q);
    finish_item(q);
    last_item=q;
  endtask
endclass

class axi4s_packet_seq extends axi4s_block_seq;
  `uvm_object_utils(axi4s_packet_seq)
  constraint variant { count>1; }
  function new(string name="axi4s_packet_seq");
    super.new(name);
  endfunction
endclass

class axi4s_single_seq extends axi4s_block_seq;
  `uvm_object_utils(axi4s_single_seq)
  constraint variant { count==1; }
  function new(string name="axi4s_single_seq");
    super.new(name);
  endfunction
endclass

class axi4s_continuous_seq extends axi4s_block_seq;
  `uvm_object_utils(axi4s_continuous_seq)
  constraint variant { gap==0; }
  function new(string name="axi4s_continuous_seq");
    super.new(name);
  endfunction
endclass

class axi4s_sparse_seq extends axi4s_block_seq;
  `uvm_object_utils(axi4s_sparse_seq)
  constraint variant { keep[0]!=15; }
  function new(string name="axi4s_sparse_seq");
    super.new(name);
  endfunction
endclass

class axi4s_position_seq extends axi4s_block_seq;
  `uvm_object_utils(axi4s_position_seq)
  constraint variant { keep[0]!=0; strobe[0]==0; }
  function new(string name="axi4s_position_seq");
    super.new(name);
  endfunction
endclass

class axi4s_capture_seq extends uvm_sequence #(axi4s_item);
  `uvm_object_utils(axi4s_capture_seq)
  axi4s_item last_item;
  function new(string name="axi4s_capture_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=axi4s_item::type_id::create("capture");
    start_item(last_item);
    last_item.capture=1;
    finish_item(last_item);
  endtask
endclass

class axi4s_error_seq extends uvm_sequence #(axi4s_item);
  `uvm_object_utils(axi4s_error_seq)
  axi4s_item last_item;
  function new(string name="axi4s_error_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=axi4s_item::type_id::create("fault");
    start_item(last_item);
    last_item.inj=axi4s_item::ILLEGAL_STROBE;
    last_item.exp_chk_id=axi4s_chk_pkg::FAULT_ID;
    finish_item(last_item);
  endtask
endclass
