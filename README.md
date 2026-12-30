# AXI4-Stream · axi4s_vip

**Development preview · NOT_RUN · no approved gates**

32-bit source, TKEEP and TLAST with backpressure. Deferred scope includes Sparse lane remapping, routing sidebands and sink driver.

[Draft contract](spec/axi4s_vip_spec.md) · [Interface and transfer task](hdl/axi4s_if.sv) · [Active example](examples/quickstart/axi4s_quickstart.sv) · [Passive example](examples/passive/axi4s_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate axi4s_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/axi4s_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.
