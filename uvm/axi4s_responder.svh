// SPDX-License-Identifier: Apache-2.0
class axi4s_responder extends uvm_component;
  `uvm_component_utils(axi4s_responder)
  virtual axi4s_responder_if vif;
  uvm_analysis_port #(axi4s_responder_pkg::packet) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual axi4s_responder_if)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing axi4s_responder_if")
  endfunction
  task post(axi4s_responder_pkg::packet response);
    vif.replies.put(response);
  endtask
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
