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
      logic last;
    } beat_t;
    beat_t stream[$];
    int unsigned gaps[$]; // idle cycles before each explicit beat
    int status;
    // Preserve position bytes and their offsets, including X/Z on TDATA.
    // Explicit streams may contain zero transfers after null suppression.
    bit stream_only;
    function bit extract_lanes(output logic [7:0] bytes[$],output bit positions[$]);
      bytes.delete(); positions.delete();
      if(status || (!stream_only && !stream.size())) return 0;
      foreach(stream[i]) begin
        if($isunknown({stream[i].keep,stream[i].strb}) ||
           (stream[i].strb & ~stream[i].keep)!==0) begin
          bytes.delete(); positions.delete(); return 0;
        end
        for(int lane=0;lane<DW/8;lane++) if(stream[i].keep[lane]) begin
          bytes.push_back(stream[i].data[8*lane+:8]);
          positions.push_back(!stream[i].strb[lane]);
        end
      end
      return 1;
    endfunction
    int unsigned accepted_count,stall_cycles;
    bit unstable,withdrawn,reset_abort;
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
      gaps=source.gaps;
      stream=source.stream; stream_only=source.stream_only;
      accepted_count=source.accepted_count;
      stall_cycles=source.stall_cycles; unstable=source.unstable;
      withdrawn=source.withdrawn; reset_abort=source.reset_abort;
      status=source.status;
    endfunction
    virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
      self_t other;
      if(!$cast(other,rhs) || other==null) return 0;
      if(gaps!==other.gaps) return 0;
      if(status!=other.status || accepted_count!=other.accepted_count) return 0;
      if(stall_cycles!=other.stall_cycles || unstable!=other.unstable ||
         withdrawn!=other.withdrawn || reset_abort!=other.reset_abort) return 0;
      if(stream.size() || other.stream.size()) return stream===other.stream;
      if(stream_only || other.stream_only) return stream_only==other.stream_only;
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

  // Merge complete single-route streams before issuing one sequencer item.
  class interleave_seq #(int DW=64,IW=8,TW=8,UW=8) extends uvm_sequence #(transfer_item #(DW,IW,TW,UW));
    typedef interleave_seq #(DW,IW,TW,UW) self_t;
    typedef transfer_item #(DW,IW,TW,UW) item_t;
    typedef item_t::beat_t beat_t;
    typedef bit [IW+TW-1:0] route_t;
    `uvm_object_param_utils(self_t)
    item_t inputs[$],command;
    int unsigned quantum[$],accepted[$];
    int unsigned owner[$];
    bit byte_weighted,packet_atomic,queue_same_route;
    longint unsigned accepted_bytes[$];
    int unsigned accepted_packets[$];

    function void append_beat(input int i,j);
      command.stream.push_back(inputs[i].stream[j]);
      command.gaps.push_back(inputs[i].gaps.size()?inputs[i].gaps[j]:0);
      owner.push_back(i);
    endfunction

    function bit eligible(input int i,const ref int cursor[],predecessors[]);
      int predecessor;
      if(cursor[i]>=inputs[i].stream.size()) return 0;
      if(!predecessors.size()) return 1;
      predecessor=predecessors[i];
      if(predecessor<0) return 1;
      return cursor[predecessor]==inputs[predecessor].stream.size();
    endfunction

    // Keep credit across turns. Skip whole rounds in which no unit can fit.
    function void schedule_bytes(input int predecessors[]={});
      longint unsigned credit[],cost[],skip;
      int cursor[],limit[];
      int remaining;
      remaining=inputs.size();
      credit=new[remaining]; cost=new[remaining];
      cursor=new[remaining]; limit=new[remaining];
      while(remaining) begin
        skip='1;
        foreach(inputs[i]) begin
          int unsigned grant;
          if(!eligible(i,cursor,predecessors)) continue;
          grant=quantum.size()?quantum[i]:DW/8;
          credit[i]+=grant;
          while(cursor[i]<inputs[i].stream.size()) begin
            if(cursor[i]==limit[i]) begin
              cost[i]=0;
              do begin
                beat_t b=inputs[i].stream[limit[i]];
                int n=$countones(b.keep);
                cost[i]+=(n?n:1);
                limit[i]++;
                if(b.last) break;
              end while(packet_atomic);
            end
            if(cost[i]>credit[i]) begin
              longint unsigned extra;
              extra=(cost[i]-credit[i]-1)/grant;
              if(extra<skip) skip=extra;
              break;
            end
            credit[i]-=cost[i];
            while(cursor[i]<limit[i]) begin
              append_beat(i,cursor[i]);
              cursor[i]++;
            end
          end
          if(cursor[i]==inputs[i].stream.size()) remaining--;
        end
        if(remaining && skip) foreach(inputs[i])
          if(eligible(i,cursor,predecessors))
            credit[i]+=skip*(quantum.size()?quantum[i]:DW/8);
      end
    endfunction
    int status;
    function new(string name="interleave_seq");
      super.new(name);
    endfunction
    function bit plan();
      int last_in_route[route_t];
      int cursor[],predecessors[];
      int remaining;
      longint unsigned beats;
      beats=0; accepted_bytes.delete(); accepted_packets.delete();
      status=1; command=null;
      owner.delete(); accepted.delete();
      if(!inputs.size() || (quantum.size() && quantum.size()!=inputs.size())) return 0;
      foreach(quantum[i]) if($isunknown(quantum[i])) return 0;
      predecessors=new[inputs.size()];
      foreach(inputs[i]) begin
        route_t key;
        item_t src=inputs[i];
        if(src==null || !src.stream.size() || src.stream[$].last!==1) return 0;
        if(src.gaps.size() && src.gaps.size()!=src.stream.size()) return 0;
        if(byte_weighted && quantum.size() && !quantum[i]) return 0;
        for(int j=0;j<src.gaps.size();j++) if($isunknown(src.gaps[j])) return 0;
        beats+=src.stream.size();
        if(beats>32'h7fffffff) return 0;
        key={src.stream[0].id,src.stream[0].dest};
        if(last_in_route.exists(key)) begin
          if(!queue_same_route) return 0;
          predecessors[i]=last_in_route[key];
        end else predecessors[i]=-1;
        last_in_route[key]=i;
        foreach(src.stream[j]) begin
          beat_t b=src.stream[j];
          if({b.id,b.dest}!==key || $isunknown({b.keep,b.strb,b.last}) ||
             (b.strb & ~b.keep)!==0) return 0;
        end
      end
      command=new("interleaved");
      cursor=new[inputs.size()]; remaining=inputs.size();
      repeat(inputs.size()) begin
        accepted.push_back(0); accepted_bytes.push_back(0); accepted_packets.push_back(0);
      end
      if(byte_weighted) begin schedule_bytes(predecessors); status=0; return 1; end
      while(remaining) begin
        foreach(inputs[i]) begin
          int unsigned grant;
          if(!eligible(i,cursor,predecessors)) continue;
          grant=packet_atomic?0:(quantum.size()?quantum[i]:1);
          do begin
            beat_t b=inputs[i].stream[cursor[i]];
            append_beat(i,cursor[i]); cursor[i]++;
            if(b.last) break;
            if(grant) begin
              grant--;
              if(!grant) break;
            end
          end while(cursor[i]<inputs[i].stream.size());
          if(cursor[i]==inputs[i].stream.size()) remaining--;
        end
      end
      status=0; return 1;
    endfunction
    virtual task body();
      if(!plan()) return;
      start_item(command); finish_item(command);
      status=command.status;
      for(int i=0;i<command.accepted_count && i<owner.size();i++) begin
        accepted[owner[i]]++;
        accepted_bytes[owner[i]]+=$countones(command.stream[i].keep);
        if(command.stream[i].last) accepted_packets[owner[i]]++;
      end
    endtask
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
        req.accepted_count=0; req.reset_abort=0; req.stall_cycles=0;
        if(req.gaps.size() && req.gaps.size()!=req.stream.size()) begin
          req.status=1; seq_item_port.item_done(); continue;
        end
        if(req.stream_only && !req.stream.size()) begin
          req.status=0;
          seq_item_port.item_done();
          continue;
        end
        fork
          begin
            bit accepted;
            if(req.stream.size()) begin
              @(negedge bus.clk);
              foreach(req.stream[i]) begin
                if(bus.rst_n!==1 || (req.stream[i].strb & ~req.stream[i].keep)!==0) break;
                if(req.gaps.size() && req.gaps[i]) begin
                  bus.tvalid=0;
                  repeat(req.gaps[i]) @(negedge bus.clk);
                end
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
          begin
            wait(bus.rst_n!==1);
            req.reset_abort=1;
          end
          forever begin
            @(bus.monitor_cb);
            if(bus.monitor_cb.tvalid===1 && bus.monitor_cb.tready!==1 &&
               bus.monitor_cb.rst_n===1) req.stall_cycles++;
          end
          begin
            repeat(watchdog) @(posedge bus.clk);
            @(negedge bus.clk);
            #1ps;
          end
        join_any
        disable fork;
        if(!done) begin
          req.reset_abort|=bus.rst_n!==1;
          req.status=req.reset_abort?2:4; bus.tvalid=0;
        end else if(req.status==2 && bus.rst_n!==1) req.reset_abort=1;
        seq_item_port.item_done();
      end
    endtask
  endclass

  class beat_monitor #(int DW=64,IW=8,TW=8,UW=8, type VIF=virtual axi4s_wide_source_if #(DW,IW,TW,UW)) extends uvm_monitor;
    typedef beat_monitor #(DW,IW,TW,UW,VIF) self_t;
    `uvm_component_param_utils(self_t)
    typedef VIF vif_t;
    typedef transfer_item #(DW,IW,TW,UW) item_t;
    uvm_analysis_port #(item_t) observed,interrupted,packets,partial_packets;
    typedef bit [IW+TW-1:0] route_t;
    typedef item_t::beat_t beat_t;
    item_t contexts[route_t];
    longint unsigned cycle_count,last_seen[route_t];
    bit discarding[route_t];
    int unsigned packet_limit=65536,packet_timeout=0;
    bit assemble_packets=1;

    function void expire(input bit reset);
      route_t stale[$];
      if(reset || packet_timeout) foreach(contexts[key]) begin
        if(reset || cycle_count-last_seen[key]>packet_timeout) stale.push_back(key);
      end
      foreach(stale[i]) begin
        route_t key=stale[i];
        item_t q=contexts[key];
        contexts.delete(key); last_seen.delete(key);
        q.reset_abort=reset; q.status=reset?2:4;
        if(!reset) discarding[key]=1;
        partial_packets.write(q);
      end
      if(reset) discarding.delete();
    endfunction

    function void assemble(input item_t sample_in,input beat_t beat);
      route_t key;
      item_t q;
      if($isunknown({beat.id,beat.dest})) begin
        foreach(contexts[k]) contexts[k].status=1;
        q=new("unknown_route"); q.copy(sample_in);
        q.stream.push_back(beat); q.status=1;
        partial_packets.write(q); return;
      end
      key={beat.id,beat.dest};
      if(discarding.exists(key)) begin
        if(beat.last===1) discarding.delete(key);
        return;
      end
      if(!contexts.exists(key)) begin
        q=new("packet"); q.id=beat.id; q.dest=beat.dest;
        contexts[key]=q;
      end else q=contexts[key];
      last_seen[key]=cycle_count;
      q.stream.push_back(beat); q.accepted_count++;
      q.data=beat.data; q.keep=beat.keep; q.strb=beat.strb;
      q.user=beat.user; q.last=beat.last;
      q.stall_cycles+=sample_in.stall_cycles;
      q.unstable|=sample_in.unstable;
      if(sample_in.status) q.status=1;
      if(beat.last===1) begin
        contexts.delete(key); last_seen.delete(key);
        packets.write(q);
      end else if($isunknown(beat.last) || (packet_limit && q.accepted_count>=packet_limit)) begin
        q.status=$isunknown(beat.last)?1:3;
        contexts.delete(key); last_seen.delete(key); discarding[key]=1;
        partial_packets.write(q);
      end
    endfunction
    vif_t bus;
    function new(string name,uvm_component parent);
      super.new(name,parent); observed=new("observed",this); interrupted=new("interrupted",this);
      packets=new("packets",this); partial_packets=new("partial_packets",this);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      void'(uvm_config_db #(bit)::get(this,"","assemble_packets",assemble_packets));
      void'(uvm_config_db #(int unsigned)::get(this,"","packet_limit",packet_limit));
      void'(uvm_config_db #(int unsigned)::get(this,"","packet_timeout",packet_timeout));
      if(!uvm_config_db #(vif_t)::get(this,"","vif",bus) &&
         !uvm_config_db #(vif_t)::get(get_parent(),"driver","vif",bus))
        `uvm_fatal("PROFILE","Missing monitor interface")
    endfunction
    task run_phase(uvm_phase phase);
      item_t item;
      logic [DW+DW/4+IW+TW+UW:0] baseline,current;
      forever begin
        @(bus.monitor_cb);
        cycle_count++;
        if(assemble_packets) expire(bus.monitor_cb.rst_n!==1);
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
        if(assemble_packets) assemble(item,current);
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

  class width_converter #(int SDW=32,MDW=64,IW=8,TW=8,U=1,
      bit PER_BYTE=0,COMPACT=1,DROP_NULL=0,FOLD_LAST=0,PRESERVE_BEATS=0,int OUTPUT_USER_BITS=U,
      axi4s_packing_pkg::sideband_presence_t INPUT_PRESENT='1,int unsigned NO_LAST_PERIOD=1,
      bit METADATA_ONLY=0,POSITION_AS_DATA=0,bit [7:0] POSITION_FILL=8'h00,bit OUTPUT_NO_KEEP=0);
    localparam int SU=U>0?(PER_BYTE?SDW/8:1)*U:1;
    localparam int MU=OUTPUT_USER_BITS>0?(PER_BYTE?MDW/8:1)*OUTPUT_USER_BITS:1;
    typedef transfer_item #(SDW,IW,TW,SU) src_t;
    typedef transfer_item #(MDW,IW,TW,MU) dst_t;
    typedef axi4s_packing_pkg::repacker #(SDW/8,MDW/8,IW,TW,U,PER_BYTE,COMPACT,DROP_NULL,FOLD_LAST,
                                       PRESERVE_BEATS,OUTPUT_USER_BITS,INPUT_PRESENT,NO_LAST_PERIOD,
                                       METADATA_ONLY,POSITION_AS_DATA,POSITION_FILL,OUTPUT_NO_KEEP) packing_t;
    static function bit convert(input src_t source,output dst_t converted);
      packing_t state;
      packing_t::beat_t b;
      src_t::beat_t incoming[$];
      converted=null;
      if(source==null || SDW<8 || SDW%8 || MDW<8 || MDW%8 ||
         IW<1 || TW<1 || U<0 || OUTPUT_USER_BITS<0 || (!PER_BYTE && U!=OUTPUT_USER_BITS) ||
         (METADATA_ONLY && !INPUT_PRESENT.keep && SDW!=8)) return 0;
      state=new();
      incoming=source.stream;
      if(!source.stream_only && !incoming.size()) incoming.push_back({source.data,source.keep,source.strb,
                                               source.id,source.dest,source.user,source.last});
      foreach(incoming[i]) begin
        if(!state.push(incoming[i].data,incoming[i].keep,incoming[i].strb,
                       incoming[i].id,incoming[i].dest,incoming[i].user,incoming[i].last))
          return 0;
      end
      converted=new("converted"); converted.stream_only=1;
      while(state.pop(1,b,1)) converted.stream.push_back(b);
      if(state.output_error) begin converted=null; return 0; end
      return 1;
    endfunction
  endclass
endpackage
