class axi4s_coverage extends uvm_subscriber #(axi4s_sample);
  `uvm_component_utils(axi4s_coverage)
  covergroup pin_cg with function sample(logic drive_bit, logic sense_bit);
    option.per_instance=1;
    drive_cp: coverpoint drive_bit;
    sense_cp: coverpoint sense_bit;
    pair: cross drive_cp,sense_cp;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent); pin_cg=new;
  endfunction
  function void write(axi4s_sample t);
    pin_cg.sample(t.tvalid,t.tready);
  endfunction
endclass

class axi4s_transfer_coverage extends uvm_subscriber #(axi4s_transfer);
  `uvm_component_utils(axi4s_transfer_coverage)
  typedef axi4s_transfer item_t;
  // COV-AXI4S-OUTCOME
  covergroup outcomes with function sample(bit aborted,bit malformed);
    option.per_instance=1;
    reset_abort: coverpoint aborted;
    invalid_frame: coverpoint malformed;
  endgroup
  // COV-AXI4S-MODES
  covergroup modes with function sample(item_t x,int unsigned n);
    option.per_instance=1;
    span: coverpoint n {
      bins zero={0}; bins single={1}; bins short_block={[2:4]};
      bins medium_block={[5:16]}; bins long_block={[17:$]};
    }
    cp_id: coverpoint x.id { option.auto_bin_max=16; }
    cp_dest: coverpoint x.dest { option.auto_bin_max=16; }
    by_length: cross cp_id,span;
    by_dest: cross cp_id,cp_dest;
  endgroup
  covergroup beats with function sample(logic [3:0] value,logic [3:0] strobes);
    option.per_instance=1;
    data_count: coverpoint $countones(strobes) { bins n[]={[0:4]}; }
    position_count: coverpoint $countones(value & ~strobes) { bins n[]={[0:4]}; }
    empty_beat: coverpoint (value==0);
    valid_lanes: coverpoint value { option.auto_bin_max=16; }
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent);
    outcomes=new();
    modes=new();
    beats=new();
  endfunction
  virtual function void write(item_t t);
    outcomes.sample(t.aborted_by_reset,t.malformed);
    if(t.aborted_by_reset || t.malformed) return;
    modes.sample(t,t.words.size());
    foreach(t.keep[i]) beats.sample(t.keep[i],t.strobes[i]);
  endfunction
endclass
