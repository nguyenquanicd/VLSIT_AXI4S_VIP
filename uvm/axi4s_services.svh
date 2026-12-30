// SPDX-License-Identifier: Apache-2.0
// Commands execute in the active driver under its reset and timeout policy.
virtual class axi4s_service_item extends axi4s_item;
  function new(string name="axi4s_service_item");
    super.new(name);
    extended_mode=1;
  endfunction
  pure virtual task execute(virtual axi4s_if bus);
endclass

class axi4s_service_seq #(type CMD=axi4s_item) extends uvm_sequence #(axi4s_item);
  typedef axi4s_service_seq #(CMD) self_t;
  `uvm_object_param_utils(self_t)
  CMD command;
  function new(string name="axi4s_service_seq");
    super.new(name);
    command=CMD::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("SERVICE","Missing command")
    start_item(command);
    finish_item(command);
  endtask
endclass

class axi4s_routed_packet_cmd extends axi4s_service_item;
  `uvm_object_utils(axi4s_routed_packet_cmd)
  logic [31:0] p_data[$]; // input
  logic [31:0] p_sidebands[$]; // input
  bit p_last_flags[$]; // input
  int unsigned p_gaps[$]; // input
  int unsigned p_status; // output
  function new(string name="axi4s_routed_packet_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    axi4s_routed_packet_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_data=src.p_data;
    p_sidebands=src.p_sidebands;
    p_last_flags=src.p_last_flags;
    p_gaps=src.p_gaps;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    axi4s_routed_packet_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_data!==other.p_data) return 0;
    if(p_sidebands!==other.p_sidebands) return 0;
    if(p_last_flags!==other.p_last_flags) return 0;
    if(p_gaps!==other.p_gaps) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual axi4s_if bus);
    bus.routed_packet(p_data,
      p_sidebands,
      p_last_flags,
      p_gaps,
      p_status);
    status=p_status;
  endtask
endclass
typedef axi4s_service_seq #(axi4s_routed_packet_cmd) axi4s_routed_packet_seq;

// Keep a dependent series on one sequencer. Results are independent copies.
class axi4s_chain_seq extends uvm_sequence #(axi4s_item);
  `uvm_object_utils(axi4s_chain_seq)
  axi4s_item requests[$],results[$];
  bit stop_on_error=1;
  int first_error;
  function new(string name="axi4s_chain_seq");
    super.new(name);
  endfunction
  virtual function void prepare_step(int unsigned index_in_chain,axi4s_item q);
  endfunction
  virtual task body();
    axi4s_item q;
    first_error=-1;
    results.delete();
    foreach(requests[i]) if(requests[i]==null) `uvm_fatal("CHAIN","Null request")
    if(!requests.size()) return;
    lock();
    foreach(requests[i]) begin
      if(!$cast(q,requests[i].clone()) || q==null)
        `uvm_fatal("CHAIN","Clone failed")
      prepare_step(i,q);
      start_item(q);
      finish_item(q);
      results.push_back(q);
      if(q.completion!=axi4s_item::OK) begin
        if(first_error<0) first_error=i;
        if(stop_on_error || q.aborted) break;
      end
    end
    unlock();
  endtask
endclass
