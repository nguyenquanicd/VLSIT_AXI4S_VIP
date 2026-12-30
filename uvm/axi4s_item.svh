class axi4s_item extends uvm_sequence_item;
  `uvm_object_utils(axi4s_item)
  rand bit [31:0] data;
  rand bit [3:0] keep;
  rand bit last;
  logic [31:0] result;
  typedef enum {NO_FAULT,ILLEGAL_STROBE} injection_e;
   injection_e inj=NO_FAULT;
   string exp_chk_id;
   bit aborted;
  bit extended_mode;
  bit capture;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_id = 0;
  int unsigned opt_dest = 0;
  int unsigned opt_user = 0;
  int unsigned opt_gap = 0;
  typedef enum {OK,ERROR,ABORTED_BY_RESET,TIMEOUT} completion_e;
  completion_e completion;
  time started,finished;
  constraint legal_request { !last -> keep!=0; }
  virtual function void do_copy(uvm_object rhs);
    axi4s_item source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    inj=source.inj; exp_chk_id=source.exp_chk_id;
    data=source.data;
    keep=source.keep;
    last=source.last;
    result=source.result;
    aborted=source.aborted;
    extended_mode=source.extended_mode;
    capture=source.capture;
    words=source.words;
    masks=source.masks;
    responses=source.responses;
    status=source.status;
    opt_id=source.opt_id;
    opt_dest=source.opt_dest;
    opt_user=source.opt_user;
    opt_gap=source.opt_gap;
    completion=source.completion;
    started=source.started;
    finished=source.finished;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    axi4s_item other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(extended_mode!=other.extended_mode) return 0;
    if(capture!==other.capture) return 0;
    if(extended_mode || capture) begin
      if(words!==other.words) return 0;
      if(masks!==other.masks) return 0;
      if(responses!==other.responses) return 0;
      if(opt_id!==other.opt_id) return 0;
      if(opt_dest!==other.opt_dest) return 0;
      if(opt_user!==other.opt_user) return 0;
      if(opt_gap!==other.opt_gap) return 0;
    end else begin
      if(data!==other.data) return 0;
      if(keep!==other.keep) return 0;
      if(last!==other.last) return 0;
      if(result!==other.result) return 0;
    end
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="axi4s_item";
    text={text,$sformatf(" data=%0h",data)};
    text={text,$sformatf(" keep=%0h",keep)};
    text={text,$sformatf(" last=%0h",last)};
    text={text,$sformatf(" result=%0h",result)};
    text={text,$sformatf(" aborted=%0h",aborted)};
    text={text,$sformatf(" extended_mode=%0h",extended_mode)};
    text={text,$sformatf(" capture=%0h",capture)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    foreach(masks[i]) text={text,$sformatf(" masks[%0d]=%0h",i,masks[i])};
    foreach(responses[i]) text={text,$sformatf(" responses[%0d]=%0h",i,responses[i])};
    text={text,$sformatf(" status=%0h",status)};
    text={text,$sformatf(" opt_id=%0h",opt_id)};
    text={text,$sformatf(" opt_dest=%0h",opt_dest)};
    text={text,$sformatf(" opt_user=%0h",opt_user)};
    text={text,$sformatf(" opt_gap=%0h",opt_gap)};
    text={text,$sformatf(" completion=%0h",completion)};
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("data",data,$bits(data),UVM_HEX);
    recorder.record_field("keep",keep,$bits(keep),UVM_HEX);
    recorder.record_field("last",last,$bits(last),UVM_HEX);
    recorder.record_field("result",result,$bits(result),UVM_HEX);
    recorder.record_field("aborted",aborted,$bits(aborted),UVM_HEX);
    recorder.record_field("extended_mode",extended_mode,$bits(extended_mode),UVM_HEX);
    recorder.record_field("capture",capture,$bits(capture),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    foreach(masks[i]) recorder.record_field($sformatf("masks[%0d]",i),masks[i],$bits(masks[i]),UVM_HEX);
    foreach(responses[i]) recorder.record_field($sformatf("responses[%0d]",i),responses[i],$bits(responses[i]),UVM_HEX);
    recorder.record_field("status",status,$bits(status),UVM_HEX);
    recorder.record_field("opt_id",opt_id,$bits(opt_id),UVM_HEX);
    recorder.record_field("opt_dest",opt_dest,$bits(opt_dest),UVM_HEX);
    recorder.record_field("opt_user",opt_user,$bits(opt_user),UVM_HEX);
    recorder.record_field("opt_gap",opt_gap,$bits(opt_gap),UVM_HEX);
    recorder.record_field("completion",completion,$bits(completion),UVM_HEX);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
  endfunction
  function new(string name="axi4s_item");
    super.new(name);
    data=1; keep=15; last=1;
  endfunction
endclass

class axi4s_sample extends uvm_sequence_item;
  `uvm_object_utils(axi4s_sample)
  logic tvalid;
  logic [31:0] tdata;
  logic [3:0] tkeep;
  logic tlast;
  logic tready;
  logic [3:0] tstrb;
  logic [7:0] tid;
  logic [7:0] tdest;
  logic [7:0] tuser;
  time stamp;
  function new(string name="axi4s_sample"); super.new(name); endfunction
endclass
