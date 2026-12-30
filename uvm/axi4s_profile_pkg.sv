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

    // Optional ordered beat list, including multiple TLAST markers.
    typedef struct packed {
      logic [DW-1:0] data;
      logic [DW/8-1:0] keep,strb;
      logic [IW-1:0] id;
      logic [TW-1:0] dest;
      logic [UW-1:0] user;
      bit last;
    } beat_t;
    beat_t stream[$];
    int unsigned accepted_count,stall_cycles;
    bit unstable,withdrawn,reset_abort;
    int status;
    virtual function void do_copy(uvm_object rhs);
      self_t source;
      if(!$cast(source,rhs)) begin
        `uvm_fatal("COPY","Incompatible transfer item")
        return;
      end
      super.do_copy(rhs);
      data=source.data;
      keep=source.keep;
      strb=source.strb;
      last=source.last;
      id=source.id;
      dest=source.dest;
      user=source.user;
      stream=source.stream;
      accepted_count=source.accepted_count;
      stall_cycles=source.stall_cycles; unstable=source.unstable;
      withdrawn=source.withdrawn; reset_abort=source.reset_abort;
      status=source.status;
    endfunction
    virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
      self_t other;
      if(!$cast(other,rhs) || other==null) return 0;
      if(stall_cycles!=other.stall_cycles || unstable!=other.unstable ||
         withdrawn!=other.withdrawn || reset_abort!=other.reset_abort) return 0;
      if(stream.size() || other.stream.size()) return stream===other.stream;
      if(data!==other.data) return 0;
      if(keep!==other.keep) return 0;
      if(strb!==other.strb) return 0;
      if(last!==other.last) return 0;
      if(id!==other.id) return 0;
      if(dest!==other.dest) return 0;
      if(user!==other.user) return 0;
      return 1;
    endfunction
    virtual function string convert2string();
      return $sformatf("id=%h dest=%h data=%h keep=%h last=%b stream=%p status=%0d",id,dest,data,keep,last,stream,status);
    endfunction
    virtual function void do_record(uvm_recorder recorder);
      super.do_record(recorder);
      recorder.record_string("transaction",convert2string());
      recorder.record_field("stall_cycles",stall_cycles,32,UVM_DEC);
      recorder.record_field("unstable",unstable,1,UVM_BIN);
      recorder.record_field("withdrawn",withdrawn,1,UVM_BIN);
      recorder.record_field("reset_abort",reset_abort,1,UVM_BIN);
    endfunction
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
            req.accepted_count=0;
            if(req.stream.size()) begin
              @(negedge bus.clk);
              foreach(req.stream[i]) begin
                if(bus.rst_n!==1 || (req.stream[i].strb & ~req.stream[i].keep)!==0) break;
                {bus.tdata,bus.tkeep,bus.tstrb,bus.tid,bus.tdest,bus.tuser,bus.tlast}=req.stream[i];
                bus.tvalid=1;
                do @(posedge bus.clk); while(bus.rst_n===1 && bus.tready!==1);
                if(bus.rst_n!==1) break;
                req.accepted_count++; @(negedge bus.clk);
              end
              bus.tvalid=0; accepted=req.accepted_count==req.stream.size();
            end else begin
              bus.beat(req.data,req.keep,req.strb,req.last,req.id,req.dest,req.user,accepted);
              req.accepted_count=accepted;
            end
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

  class beat_monitor #(int DW=64,IW=8,TW=8,UW=8, type VIF=virtual axi4s_wide_source_if #(DW,IW,TW,UW)) extends uvm_monitor;
    typedef beat_monitor #(DW,IW,TW,UW,VIF) self_t;
    `uvm_component_param_utils(self_t)
    typedef VIF vif_t;
    typedef transfer_item #(DW,IW,TW,UW) item_t;
    uvm_analysis_port #(item_t) observed,interrupted;
    vif_t bus;
    function new(string name,uvm_component parent);
      super.new(name,parent); observed=new("observed",this); interrupted=new("interrupted",this);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if(!uvm_config_db #(vif_t)::get(this,"","vif",bus) &&
         !uvm_config_db #(vif_t)::get(get_parent(),"driver","vif",bus))
        `uvm_fatal("PROFILE","Missing monitor interface")
    endfunction
    task run_phase(uvm_phase phase);
      item_t item;
      logic [DW+DW/4+IW+TW+UW:0] baseline,current;
      forever begin
        @(bus.monitor_cb);
        if(bus.monitor_cb.rst_n!==1 || bus.monitor_cb.tvalid!==1) begin
          if(item!=null) begin
            item.reset_abort=bus.monitor_cb.rst_n!==1;
            item.withdrawn=!item.reset_abort;
            item.status=2; interrupted.write(item); item=null;
          end
          continue;
        end
        current={bus.monitor_cb.tdata,bus.monitor_cb.tkeep,bus.monitor_cb.tstrb,
                 bus.monitor_cb.tid,bus.monitor_cb.tdest,bus.monitor_cb.tuser,bus.monitor_cb.tlast};
        if(item==null) begin
          item=item_t::type_id::create("sample"); baseline=current;
        end else if(current!==baseline) item.unstable=1;
        item.id=bus.monitor_cb.tid; item.dest=bus.monitor_cb.tdest; item.user=bus.monitor_cb.tuser;
        item.data=bus.monitor_cb.tdata; item.strb=bus.monitor_cb.tstrb; item.keep=bus.monitor_cb.tkeep;
        item.last=bus.monitor_cb.tlast;
        if($isunknown({bus.monitor_cb.tid,bus.monitor_cb.tdest,bus.monitor_cb.tlast,
                       bus.monitor_cb.tkeep,bus.monitor_cb.tstrb,bus.monitor_cb.tready}) ||
           (item.strb & ~item.keep)!==0 || item.unstable) item.status=1;
        if(bus.monitor_cb.tready!==1) begin item.stall_cycles++; continue; end
        item.accepted_count=1;
        observed.write(item); item=null;
      end
    endtask
  endclass

  class transfer_monitor #(int DW=64,IW=8,TW=8,UW=8)
      extends beat_monitor #(DW,IW,TW,UW,virtual axi4s_wide_source_if #(DW,IW,TW,UW));
    typedef transfer_monitor #(DW,IW,TW,UW) self_t;
    `uvm_component_param_utils(self_t)
    function new(string name,uvm_component parent);
      super.new(name,parent);
    endfunction
  endclass

  class sink_monitor #(int DW=64,IW=8,TW=8,UW=8)
      extends beat_monitor #(DW,IW,TW,UW,virtual axi4s_responder_if #(DW,IW,TW,UW));
    typedef sink_monitor #(DW,IW,TW,UW) self_t;
    `uvm_component_param_utils(self_t)
    function new(string name,uvm_component parent);
      super.new(name,parent);
    endfunction
  endclass

  class source_agent #(int DW=64,IW=8,TW=8,UW=8) extends uvm_agent;
    typedef source_agent #(DW,IW,TW,UW) self_t;
    `uvm_component_param_utils(self_t)
    typedef uvm_sequencer #(transfer_item #(DW,IW,TW,UW)) sequencer_t;
    typedef source_driver #(DW,IW,TW,UW) driver_t;
    sequencer_t sequencer;
    driver_t driver;
    typedef transfer_monitor #(DW,IW,TW,UW) monitor_t;
    monitor_t monitor;
    function new(string name,uvm_component parent);
      super.new(name,parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      monitor=monitor_t::type_id::create("monitor",this);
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

  class width_converter #(int SDW=32,MDW=64,IW=8,TW=8,U=1,bit PER_BYTE=0,COMPACT=1);
    typedef transfer_item #(SDW,IW,TW,(PER_BYTE?SDW/8:1)*U) src_t;
    typedef transfer_item #(MDW,IW,TW,(PER_BYTE?MDW/8:1)*U) dst_t;
    typedef axi4s_packing_pkg::repacker #(SDW/8,MDW/8,IW,TW,U,PER_BYTE,COMPACT) packing_t;
    static function bit convert(input src_t source,output dst_t converted);
      packing_t state;
      packing_t::beat_t b;
      src_t::beat_t incoming[$];
      converted=null;
      if(source==null || SDW<8 || SDW%8 || MDW<8 || MDW%8 ||
         IW<1 || TW<1 || U<1) return 0;
      state=new();
      incoming=source.stream;
      if(!incoming.size()) incoming.push_back({source.data,source.keep,source.strb,
                                               source.id,source.dest,source.user,source.last});
      foreach(incoming[i]) begin
        if(!state.push(incoming[i].data,incoming[i].keep,incoming[i].strb,
                       incoming[i].id,incoming[i].dest,incoming[i].user,incoming[i].last))
          return 0;
      end
      converted=new("converted");
      while(state.pop(1,b)) converted.stream.push_back(b);
      return 1;
    endfunction
  endclass
endpackage
