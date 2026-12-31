# Parameterized pin checks

Set the instance bit `strict_pins` before releasing reset. It defaults to zero. Reset or disabling checks aborts pending obligations.

```systemverilog
  logic clk,rst_n,ready;
  axi4s_wide_source_if #(256,12,4,17) bus(clk,rst_n,ready);
  initial bus.strict_pins=1;
```

The source must hold data and metadata while stalled. Position bytes may carry unknown data. Strobes outside KEEP are rejected. All declared ID, destination and user bits participate.

| Assertion | Trigger cover |
| --- | --- |
| a_wide_control | c_wide_control |
| a_wide_bytes | c_wide_bytes |
| a_wide_hold | c_wide_hold |

Covers count antecedent occurrences only. Runtime verification status is NOT_RUN.
