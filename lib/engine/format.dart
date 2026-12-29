/// Number formatting: up to [places] decimals, trailing zeros removed,
/// thousands separated with commas.
String fmt(num value, [int places = 6]) {
  final v = value.toDouble();
  if (v.isNaN || v.isInfinite) return 'undefined';
  if (v != 0 && (v.abs() >= 1e15 || v.abs() < 1e-6)) {
    return v.toStringAsExponential(6);
  }
  var s = v.toStringAsFixed(places);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  if (s == '-0') return '0';
  final neg = s.startsWith('-');
  if (neg) s = s.substring(1);
  final dot = s.indexOf('.');
  final whole = dot < 0 ? s : s.substring(0, dot);
  final frac = dot < 0 ? '' : s.substring(dot);
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return '${neg ? '-' : ''}$b$frac';
}

String money(num v) => fmt(v, 2);

double parseNumber(String s) {
  final v = double.tryParse(s.replaceAll(',', '').trim());
  if (v == null || v.isNaN || v.isInfinite) {
    throw FormatException('"$s" is not a number');
  }
  return v;
}

List<double> parseNumberList(String s) {
  final parts = s.split(RegExp(r'[,\s;]+')).where((e) => e.isNotEmpty);
  final out = parts.map(parseNumber).toList();
  if (out.isEmpty) throw const FormatException('Enter at least one number');
  return out;
}
