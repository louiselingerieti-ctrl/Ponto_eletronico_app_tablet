/// Lê o header `Date` no formato IMF-fixdate (RFC 9110), o único que os
/// servidores enviam hoje: `Tue, 22 Dec 2026 12:00:05 GMT`. Outro formato = null.
DateTime? parseHttpDate(String value) {
  final m = _imfFixdate.firstMatch(value.trim());
  if (m == null) return null;
  final month = _months.indexOf(m.group(2)!) + 1;
  if (month == 0) return null;
  final day = int.parse(m.group(1)!), year = int.parse(m.group(3)!);
  final h = int.parse(m.group(4)!), min = int.parse(m.group(5)!), s = int.parse(m.group(6)!);
  if (h > 23 || min > 59 || s > 60) return null;
  final d = DateTime.utc(year, month, day, h, min, s);
  // 31 de fevereiro "vira" março no DateTime: recusa.
  return d.day == day && d.month == month ? d : null;
}

final _imfFixdate = RegExp(r'^(?:Mon|Tue|Wed|Thu|Fri|Sat|Sun), (\d{2}) ([A-Z][a-z]{2}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$');
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
