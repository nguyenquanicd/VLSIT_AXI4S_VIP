# AXI4-Stream metadata-only width conversion

Set `METADATA_ONLY=1` on `axi4s_width_adapter`, `axi4s_async_width_adapter` or `width_converter` when both interfaces omit TDATA and TSTRB. The existing data-width parameters describe logical lane counts. For example, SDW=24 describes three input lanes and MDW=40 describes five output lanes when both endpoints use TKEEP.

If source TKEEP is absent, clear `INPUT_PRESENT.keep` and set SDW=8. The converter treats each input beat as one kept metadata lane. If the destination omits TKEEP as well, use MDW=8 and a source profile that always emits a kept lane, since an interface without TKEEP cannot represent an empty terminator or null padding.

Leave the TDATA and TSTRB ports unconnected on a metadata-only link. The shared repacker ignores their input values and emits canonical zero data and TSTRB equal to TKEEP for the generic VIP transaction type. Kept lanes carry TUSER through packing, width matching and padding. TID, TDEST and TLAST retain their usual semantics, including optional TLAST generation.

For example, use `axi4s_async_width_adapter #(.SDW(24),.MDW(40),.PER_BYTE(1),.U(2),.METADATA_ONLY(1))` for a metadata-only stream with three input lane qualifiers, five output lane qualifiers and two USER bits per lane.

See [Arm AMBA AXI-Stream §3.1.5](https://documentation-service.arm.com/static/64819f1516f0f201aa6b963c#page=35).

Runtime qualification remains NOT_RUN.
