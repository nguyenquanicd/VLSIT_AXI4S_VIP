// SPDX-License-Identifier: Apache-2.0
class axi4s_typed_responder #(int DW=32,IW=8,TW=8,UW=8) extends uvm_component;
  typedef axi4s_typed_responder #(DW,IW,TW,UW) self_t;
  typedef virtual axi4s_responder_if #(DW,IW,TW,UW) vif_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  uvm_analysis_port #(axi4s_responder_pkg::packet) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing axi4s_responder_if")
  endfunction
  task post(axi4s_responder_pkg::packet response);
    axi4s_responder_pkg::packet snapshot;
    if(response==null) `uvm_fatal("REPLY","Null policy packet")
    snapshot=new response;
    vif.replies.put(snapshot);
  endtask
  function void post_key(input bit [IW+TW-1:0] k,input axi4s_responder_pkg::packet response);
    vif.post_key(k,response);
  endfunction
  // One designated consumer returns the original analysis handle.
  function bit acknowledge(axi4s_responder_pkg::packet p);
    return vif.acknowledge(p);
  endfunction
  function int unsigned outstanding_deliveries();
    return vif.outstanding_deliveries();
  endfunction
  task run_phase(uvm_phase phase);
    axi4s_responder_pkg::packet p;
    fork
      vif.serve();
      forever begin
        vif.requests.get(p);
        observed.write(p);
      end
    join
  endtask
endclass

// Keep the original factory name and default virtual interface type.
class axi4s_responder extends axi4s_typed_responder #();
  `uvm_component_utils(axi4s_responder)
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
endclass
