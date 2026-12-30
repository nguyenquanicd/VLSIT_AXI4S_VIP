class axi4s_seq extends uvm_sequence #(axi4s_item);
  `uvm_object_utils(axi4s_seq)
  axi4s_item transaction;
  function new(string name="axi4s_seq"); super.new(name); endfunction
  task body();
    if(transaction==null) transaction=axi4s_item::type_id::create("transaction");
    start_item(transaction); finish_item(transaction);
  endtask
endclass
