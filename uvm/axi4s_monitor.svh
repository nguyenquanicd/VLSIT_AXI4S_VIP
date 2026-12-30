// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class axi4s_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  logic [7:0] id;
  logic [7:0] dest;
  logic [7:0] users[$];
  logic [3:0] keep[$];
  logic [3:0] strobes[$];
  string reason;
  `uvm_object_utils(axi4s_transfer)
  virtual function void do_copy(uvm_object rhs);
    axi4s_transfer source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    started=source.started;
    finished=source.finished;
    aborted_by_reset=source.aborted_by_reset;
    malformed=source.malformed;
    start_cycle=source.start_cycle;
    words=source.words;
    id=source.id;
    dest=source.dest;
    users=source.users;
    keep=source.keep;
    strobes=source.strobes;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    axi4s_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(words!==other.words) return 0;
    if(id!==other.id) return 0;
    if(dest!==other.dest) return 0;
    if(users!==other.users) return 0;
    if(keep!==other.keep) return 0;
    if(strobes!==other.strobes) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="axi4s_transfer";
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    text={text,$sformatf(" aborted_by_reset=%0h",aborted_by_reset)};
    text={text,$sformatf(" malformed=%0h",malformed)};
    text={text,$sformatf(" start_cycle=%0h",start_cycle)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    text={text,$sformatf(" id=%0h",id)};
    text={text,$sformatf(" dest=%0h",dest)};
    foreach(users[i]) text={text,$sformatf(" users[%0d]=%0h",i,users[i])};
    foreach(keep[i]) text={text,$sformatf(" keep[%0d]=%0h",i,keep[i])};
    foreach(strobes[i]) text={text,$sformatf(" strobes[%0d]=%0h",i,strobes[i])};
    text={text," ",reason};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
    recorder.record_field("aborted_by_reset",aborted_by_reset,$bits(aborted_by_reset),UVM_HEX);
    recorder.record_field("malformed",malformed,$bits(malformed),UVM_HEX);
    recorder.record_field("start_cycle",start_cycle,$bits(start_cycle),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    recorder.record_field("id",id,$bits(id),UVM_HEX);
    recorder.record_field("dest",dest,$bits(dest),UVM_HEX);
    foreach(users[i]) recorder.record_field($sformatf("users[%0d]",i),users[i],$bits(users[i]),UVM_HEX);
    foreach(keep[i]) recorder.record_field($sformatf("keep[%0d]",i),keep[i],$bits(keep[i]),UVM_HEX);
    foreach(strobes[i]) recorder.record_field($sformatf("strobes[%0d]",i),strobes[i],$bits(strobes[i]),UVM_HEX);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="axi4s_transfer");
    super.new(name); started=$time;
  endfunction
endclass

class axi4s_monitor extends uvm_monitor;
  `uvm_component_utils(axi4s_monitor)
  axi4s_cfg cfg;
  uvm_analysis_port #(axi4s_sample) samples;
  typedef axi4s_transfer transfer_t;
  uvm_analysis_port #(transfer_t) transfers,internal_ap;
  uvm_analysis_port #(int unsigned) outstanding_ap;
  bit in_reset=1;
  int unsigned outstanding;
  longint unsigned cycle_count;
  protected transfer_t active_items[$];
  protected uvm_phase current_phase;
  function transfer_t begin_transfer(string label);
    transfer_t item;
    item=transfer_t::type_id::create(label);
    item.start_cycle=cycle_count;
    if(!outstanding) current_phase.raise_objection(this,"receiving");
    active_items.push_back(item);
    outstanding=active_items.size(); outstanding_ap.write(outstanding);
    return item;
  endfunction
  virtual function void post_observe(transfer_t item);
  endfunction
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
    internal_ap.write(item);
    post_observe(item);
    if(cfg.trace_en) `uvm_info("OBSERVED",item.convert2string(),UVM_MEDIUM)
    if(cfg.en_monitor_ap) transfers.write(item);
    outstanding_ap.write(outstanding);
    if(!outstanding) current_phase.drop_objection(this,"received");
  endfunction
  function void terminate_partial(bit reset,string reason="framing");
    while(active_items.size()) begin
      transfer_t partial;
      partial=active_items[0]; partial.aborted_by_reset=reset; partial.malformed=!reset; partial.reason=reason;
      publish(partial);
    end
    flush_decoder();
  endfunction
  function new(string name,uvm_component parent);
    super.new(name,parent); transfers=new("transfers",this);
    internal_ap=new("internal_ap",this);
    outstanding_ap=new("outstanding_ap",this); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    axi4s_sample pkt;
    current_phase=phase;
    if(cfg.drain_time_ns) phase.phase_done.set_drain_time(this,cfg.drain_time_ns*1ns);
    flush_decoder();
    forever begin
      @(cfg.vif.mon);
      cycle_count++;
      if(cfg.vif.mon.rst_n!==1) begin
        if(!in_reset) terminate_partial(1);
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        expire_pending();
      pkt=axi4s_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.tvalid=cfg.vif.mon.tvalid;
      pkt.tdata=cfg.vif.mon.tdata;
      pkt.tkeep=cfg.vif.mon.tkeep;
      pkt.tlast=cfg.vif.mon.tlast;
      pkt.tready=cfg.vif.mon.tready;
      pkt.tstrb=cfg.vif.mon.tstrb;
      pkt.tid=cfg.vif.mon.tid;
      pkt.tdest=cfg.vif.mon.tdest;
      pkt.tuser=cfg.vif.mon.tuser;
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask
  transfer_t streams[bit[15:0]];
  function void timed_out(transfer_t item);
    item.malformed=1; item.reason="timeout";
    publish(item);
  endfunction
  function bit expired(transfer_t item);
    if(item==null) return 0;
    return cycle_count-item.start_cycle>=cfg.decode_limit;
  endfunction
  function void expire_pending();
    bit [15:0] stale[$];
    foreach(streams[key]) if(expired(streams[key])) stale.push_back(key);
    foreach(stale[i]) begin
      timed_out(streams[stale[i]]);
      streams.delete(stale[i]);
    end
  endfunction
  function void flush_decoder();
    streams.delete();
  endfunction

  function void decode_step(axi4s_sample p);

    bit [15:0] key;
    transfer_t item;
    if(p.tvalid!==1 || p.tready!==1) return;
    if($isunknown({p.tid,p.tdest})) begin
      item=begin_transfer("unroutable");
      item.id=p.tid; item.dest=p.tdest; item.malformed=1; item.reason="unknown route";
      item.words.push_back(p.tdata); item.keep.push_back(p.tkeep);
      item.strobes.push_back(p.tstrb); item.users.push_back(p.tuser);
      publish(item); return;
    end
    key={p.tid,p.tdest};
    if(!streams.exists(key)) streams[key]=begin_transfer("packet");
    item=streams[key]; item.id=p.tid; item.dest=p.tdest;
    item.words.push_back(p.tdata); item.strobes.push_back(p.tstrb);
    item.keep.push_back(p.tkeep); item.users.push_back(p.tuser);
    if($isunknown({p.tkeep,p.tstrb,p.tlast}) || (p.tstrb & ~p.tkeep)!==0) begin
      item.malformed=1; item.reason="invalid byte qualifiers or TLAST";
    end
    if(p.tlast!==0) begin streams.delete(key); publish(item); end
  endfunction
endclass
