String rupiah(num value) {
  final text = value.round().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write(".");
    buffer.write(text[i]);
  }
  return "Rp$buffer";
}

String tanggal(String? iso) {
  if (iso == null || iso.isEmpty) return "-";
  final date = DateTime.tryParse(iso)?.toLocal();
  if (date == null) return "-";
  const bulan = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"];
  return "${date.day} ${bulan[date.month - 1]} ${date.year}";
}
