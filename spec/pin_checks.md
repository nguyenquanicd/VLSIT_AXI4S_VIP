# Pin checker inventory

The [requirements table](requirements.csv) lists the concurrent assertions and cover properties in the [base checker](../hdl/axi4s_checker.sv). Each row includes the property label, expression and disable condition. The first two columns retain the original baseline IDs and kinds. Status records runtime execution only. All entries remain NOT_RUN.

Enable the additional checks before releasing reset by setting the checker instance's strict_pins bit to one. For a base interface instance named bus use the following in the surrounding testbench.

~~~systemverilog
initial bus.u_checker.strict_pins = 1'b1;
~~~

Leave the bit clear for the original configuration and intentional fault injection. All properties sample on the rising reference clock. A trigger cover counts opportunities for a conditional check. It cannot establish successful completion of the consequent. These properties apply to the base interface instance. Compile-time alternatives and wide interfaces need their own signal mappings.

Check handshake signals and bytes selected by TSTRB. Null and position byte payloads are ignored.

| Additional assertion | Trigger | Required result |
|---|---|---|
| a_axi4s_handshake | `(1)` | Same sample `(!$isunknown({tvalid,tready}))` |
| a_axi4s_payload | `(tvalid)` | Same sample `(!$isunknown(tdata & {{8{tstrb[3]}},{8{tstrb[2]}},{8{tstrb[1]}},{8{tstrb[0]}}}))` |
