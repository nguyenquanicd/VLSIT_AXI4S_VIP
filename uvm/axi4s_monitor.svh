class axi4s_monitor extends uvm_monitor;
  `uvm_component_utils(axi4s_monitor)
  axi4s_cfg cfg;
  uvm_analysis_port #(axi4s_sample) samples;
  function new(string name,uvm_component parent);
    super.new(name,parent); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    axi4s_sample pkt;
    forever begin
      @(cfg.vif.mon);
      if(cfg.vif.mon.rst_n!==1) continue;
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
      samples.write(pkt);
    end
  endtask
endclass
