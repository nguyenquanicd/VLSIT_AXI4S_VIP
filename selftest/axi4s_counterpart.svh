// Expected constructor values only. No DUT behavior.
class axi4s_counterpart;
  static function bit matches(input axi4s_item item);
    return {item.data, item.keep, item.last} === 37'd63;
  endfunction
endclass
