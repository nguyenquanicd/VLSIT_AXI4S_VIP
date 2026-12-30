// SPDX-License-Identifier: Apache-2.0
package axi4s_profile_pkg;
  timeunit 1ns; timeprecision 1ps;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class transfer_item #(int DW=64,IW=8,TW=8,UW=8) extends uvm_sequence_item;
    typedef transfer_item #(DW,IW,TW,UW) self_t;
    `uvm_object_param_utils(self_t)

    rand logic [DW-1:0] data;
    rand logic [DW/8-1:0] keep,strb;
    rand bit last;
    rand bit [IW-1:0] id;
    rand bit [TW-1:0] dest;
    rand bit [UW-1:0] user;
    constraint valid_bytes { (strb & ~keep)==0; }

    int status;
    function new(string name="transfer_item");
      super.new(name);
    endfunction
  endclass

  class source_driver #(int DW=64,IW=8,TW=8,UW=8) extends uvm_driver #(transfer_item #(DW,IW,TW,UW));
    typedef source_driver #(DW,IW,TW,UW) self_t;
    `uvm_component_param_utils(self_t)
    typedef virtual axi4s_wide_source_if #(DW,IW,TW,UW) vif_t;
    vif_t bus;
    int unsigned watchdog=100000;
    function new(string name,uvm_component parent);
      super.new(name,parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if(!uvm_config_db #(vif_t)::get(this,"","vif",bus))
        `uvm_fatal("PROFILE","Missing typed source interface")
      void'(uvm_config_db #(int unsigned)::get(this,"","watchdog",watchdog));
    endfunction
    task run_phase(uvm_phase phase);
      bit done;
      bus.tvalid=0;
      forever begin
        seq_item_port.get_next_item(req);
        done=0;
        fork
          begin
            bit accepted;
            bus.beat(req.data,req.keep,req.strb,req.last,req.id,req.dest,req.user,accepted);
            req.status=accepted?0:2;
            done=1;
          end
          repeat(watchdog) @(posedge bus.clk);
        join_any
        disable fork;
        if(!done) begin req.status=4; bus.tvalid=0; end
        seq_item_port.item_done();
      end
    endtask
  endclass

  class source_agent #(int DW=64,IW=8,TW=8,UW=8) extends uvm_agent;
    typedef source_agent #(DW,IW,TW,UW) self_t;
    `uvm_component_param_utils(self_t)
    typedef uvm_sequencer #(transfer_item #(DW,IW,TW,UW)) sequencer_t;
    typedef source_driver #(DW,IW,TW,UW) driver_t;
    sequencer_t sequencer;
    driver_t driver;
    function new(string name,uvm_component parent);
      super.new(name,parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if(get_is_active()==UVM_ACTIVE) begin
        sequencer=sequencer_t::type_id::create("sequencer",this);
        driver=driver_t::type_id::create("driver",this);
      end
    endfunction
    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      if(driver!=null) driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
  endclass
endpackage
