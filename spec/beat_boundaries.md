# Preserve input beat boundaries

Set PRESERVE_BEATS on axi4s_width_adapter or axi4s_async_width_adapter. For offline conversion use the PRESERVE_BEATS width_converter parameter. The default is zero.

With preservation enabled, lanes from consecutive accepted input beats never merge. A wide beat can still split into several output beats. Only its final fragment carries the input TLAST. The converter emits the final partial fragment as soon as the output can accept it. KEEP and STRB on padding lanes are zero.

COMPACT still determines whether to remove null lanes within a beat. Select COMPACT=0 to retain their offsets within the fragment sequence. An all-null compacted beat produces one output beat. PRESERVE_BEATS takes precedence over DROP_NULL and FOLD_LAST so each input beat has an output representation. PER_BYTE still controls how USER moves with the lanes. Under backpressure the pin adapters hold the offered fragment until it is accepted.

The example converts five input lanes into fragments of up to three lanes, with two USER bits per lane and no lane compaction.

~~~systemverilog
  import axi4s_profile_pkg::*;
  typedef width_converter #(40,24,8,8,2,1,0,0,0,1) converter_t;
  function automatic bit convert(
      input converter_t::src_t input_stream,
      output converter_t::dst_t output_stream);
    return converter_t::convert(input_stream,output_stream);
  endfunction
~~~


Runtime qualification remains NOT_RUN.
