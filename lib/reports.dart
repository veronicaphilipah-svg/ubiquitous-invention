// Builds the shop owner's reports, and turns them into PDF and Excel files.
import 'dart:convert';
import 'dart:typed_data';

import 'store.dart';

const reportPeriods = ['Today', 'Yesterday', 'This week', 'This month', 'Custom dates'];
const reportTypes = ['Orders', 'Sales', 'Inventory', 'Customers'];

class Report {
  const Report(this.shop, this.title, this.sub, this.heads, this.money, this.rows, this.totals);
  final String shop, title, sub;
  final List<String> heads;
  final Set<int> money; // columns that hold Kwacha
  final List<List<Object>> rows;
  final List<(String, num, bool)> totals; // name, value, is it money
  String cell(int col, Object v) => money.contains(col) ? kwacha(v as num) : '$v';
  String fileName(DateTime now) =>
      '${title.toLowerCase().replaceAll(' ', '-')}-${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

/// First and last day of a period, both included.
(DateTime, DateTime) periodDays(String period, DateTime now) {
  final d = dayOf(now);
  return switch (period) {
    'Yesterday' => (DateTime(d.year, d.month, d.day - 1), DateTime(d.year, d.month, d.day - 1)),
    'This week' => (DateTime(d.year, d.month, d.day - (d.weekday - 1)), d),
    'This month' => (DateTime(d.year, d.month), d),
    _ => (d, d),
  };
}

Report buildReport(Store s, String type, DateTime from, DateTime to, {DateTime? now}) {
  final a = dayOf(from), b = DateTime(to.year, to.month, to.day + 1);
  final sub = a == dayOf(to) ? shortDate(a) : '${shortDate(a)} to ${shortDate(to)}';
  final list = [
    for (final o in s.orders)
      if (!o.placedAt.isBefore(a) && o.placedAt.isBefore(b)) o,
  ]..sort((x, y) => x.placedAt.compareTo(y.placedAt));
  final good = list.where((o) => o.status != cancelled).toList();
  final shop = s.settings.shopName, sales = Store.salesOf(list);
  switch (type) {
    case 'Sales':
      final m = <String, List<Object>>{};
      for (final o in good) {
        for (final i in o.items) {
          final r = m.putIfAbsent('${i.name}|${i.size}', () => [i.name, i.size, 0, 0]);
          r[2] = (r[2] as num) + i.qty;
          r[3] = (r[3] as num) + i.amount;
        }
      }
      return Report(
        shop,
        'Sales report',
        sub,
        ['Product', 'Size', 'Sold', 'Sales'],
        {3},
        m.values.toList()..sort((x, y) => (y[3] as num).compareTo(x[3] as num)),
        [
          ('Product sales', good.fold<num>(0, (t, o) => t + o.subtotal), true),
          ('Delivery fees', good.fold<num>(0, (t, o) => t + o.deliveryFee), true),
          ('Total sales, without cancelled', sales, true),
        ],
      );
    case 'Inventory':
      final n = now ?? DateTime.now();
      return Report(
        shop,
        'Inventory report',
        'Stock as of ${shortDate(n)}, ${clock(n)}',
        ['Product', 'Size', 'Category', 'Price', 'In stock', 'State'],
        {3},
        [
          for (final p in s.products)
            [
              p.name,
              p.size,
              categories[p.category] ?? '',
              p.price,
              p.stock,
              p.stock < 1
                  ? 'Out of stock'
                  : p.isLow
                  ? 'Low stock'
                  : 'In stock',
            ],
        ],
        [
          ('Products', s.products.length, false),
          ('Need restocking', s.products.where((p) => p.isLow).length, false),
          ('Stock value at selling price', s.products.fold<num>(0, (t, p) => t + p.price * p.stock), true),
        ],
      );
    case 'Customers':
      final c = s.customers(list);
      return Report(
        shop,
        'Customers report',
        sub,
        ['Customer', 'Phone', 'Orders', 'Spent', 'Last order'],
        {3},
        [
          for (final x in c) [x.name, x.phone, x.orders, x.spent, shortDate(x.last!)],
        ],
        [('Customers who ordered', c.length, false), ('Total spent, without cancelled', sales, true)],
      );
    default:
      return Report(
        shop,
        'Orders report',
        sub,
        ['Order', 'Date', 'Customer', 'Phone', 'Total', 'Method', 'Payment', 'Status'],
        {4},
        [
          for (final o in list) [o.number, '${shortDate(o.placedAt)} ${clock(o.placedAt)}', o.name, o.phone, o.total, o.method, o.payment, o.status],
        ],
        [('Orders', list.length, false), ('Cancelled', list.length - good.length, false), ('Total sales, without cancelled', sales, true)],
      );
  }
}

/// A simple A4 landscape PDF.
Uint8List reportPdf(Report r) {
  const w = 842.0, h = 595.0, mx = 40.0;
  final col = (w - 2 * mx) / r.heads.length, fit = col ~/ 5.1;
  final pages = <String>[];
  var s = StringBuffer();
  var y = h - 50;
  void text(double x, Object t, {double size = 9, bool bold = false}) {
    final safe = '$t'.replaceAll(RegExp(r'[^\x20-\x7e\xa0-\xff]'), '?').replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');
    s.write('BT /F${bold ? 2 : 1} $size Tf ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} Td ($safe) Tj ET\n');
  }

  String cut(String t) => t.length > fit ? '${t.substring(0, fit - 2)}..' : t;
  void head() {
    for (final (i, t) in r.heads.indexed) {
      text(mx + i * col, cut(t), bold: true);
    }
    s.write('$mx ${y - 5} m ${w - mx} ${y - 5} l S\n');
    y -= 20;
  }

  void newPage() {
    pages.add(s.toString());
    s = StringBuffer();
    y = h - 50;
  }

  text(mx, '${r.shop}: ${r.title}', size: 18, bold: true);
  y -= 18;
  text(mx, r.sub, size: 10);
  y -= 28;
  head();
  for (final row in r.rows) {
    if (y < 50) {
      newPage();
      head();
    }
    for (final (i, c) in row.indexed) {
      text(mx + i * col, cut(r.cell(i, c)));
    }
    y -= 16;
  }
  if (y < 50 + r.totals.length * 16) newPage();
  y -= 8;
  for (final (name, v, isMoney) in r.totals) {
    text(mx, '$name:', size: 10, bold: true);
    text(mx + 230, isMoney ? kwacha(v) : v, size: 10, bold: true);
    y -= 16;
  }
  pages.add(s.toString());

  const font = '<</Type/Font/Subtype/Type1/Encoding/WinAnsiEncoding/BaseFont/Helvetica';
  final objects = [
    '<</Type/Catalog/Pages 2 0 R>>',
    '<</Type/Pages/Count ${pages.length}/Kids[${[for (var i = 0; i < pages.length; i++) '${5 + i * 2} 0 R'].join(' ')}]>>',
    '$font>>',
    '$font-Bold>>',
    for (final (i, p) in pages.indexed) ...[
      '<</Type/Page/Parent 2 0 R/MediaBox[0 0 $w $h]/Resources<</Font<</F1 3 0 R/F2 4 0 R>>>>/Contents ${6 + i * 2} 0 R>>',
      '<</Length ${p.length}>>\nstream\n${p}endstream',
    ],
  ];
  final o = StringBuffer('%PDF-1.4\n');
  final at = <int>[];
  for (final (i, b) in objects.indexed) {
    at.add(o.length);
    o.write('${i + 1} 0 obj\n$b\nendobj\n');
  }
  final start = o.length;
  o.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final a in at) {
    o.write('${a.toString().padLeft(10, '0')} 00000 n \n');
  }
  o.write('trailer\n<</Size ${objects.length + 1}/Root 1 0 R>>\nstartxref\n$start\n%%EOF');
  return latin1.encode(o.toString());
}

/// A real Excel file with one sheet.
Uint8List reportExcel(Report r) {
  const x = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  const m = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const pk = 'http://schemas.openxmlformats.org/package/2006/';
  const ct = 'application/vnd.openxmlformats-officedocument.spreadsheetml';
  String esc(Object v) => const HtmlEscape().convert('$v'.replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'), ''));
  String cell(Object v, int style) => v is num ? '<c s="$style"><v>$v</v></c>' : '<c t="inlineStr" s="$style"><is><t>${esc(v)}</t></is></c>';
  String row(List<String> c) => '<row>${c.join()}</row>';
  final rows = [
    row([cell('${r.shop}: ${r.title}', 1)]),
    row([cell(r.sub, 0)]),
    row([]),
    row([for (final (i, h) in r.heads.indexed) cell(r.money.contains(i) ? '$h (K)' : h, 1)]),
    for (final l in r.rows) row([for (final (i, c) in l.indexed) cell(c, r.money.contains(i) ? 2 : 0)]),
    row([]),
    for (final (name, v, isMoney) in r.totals) row([cell(isMoney ? '$name (K)' : name, 1), cell(v, isMoney ? 2 : 0)]),
  ].join();
  return _zip({
    '[Content_Types].xml':
        '$x<Types xmlns="${pk}content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="$ct.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="$ct.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="$ct.styles+xml"/></Types>',
    '_rels/.rels': '$x<Relationships xmlns="${pk}relationships"><Relationship Id="rId1" Type="$rel/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml': '$x<workbook xmlns="$m" xmlns:r="$rel"><sheets><sheet name="${r.title}" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$x<Relationships xmlns="${pk}relationships"><Relationship Id="rId1" Type="$rel/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="$rel/styles" Target="styles.xml"/></Relationships>',
    'xl/styles.xml':
        '$x<styleSheet xmlns="$m"><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders>'
        '<cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="3"><xf xfId="0"/><xf xfId="0" fontId="1" applyFont="1"/><xf xfId="0" numFmtId="4" applyNumberFormat="1"/></cellXfs></styleSheet>',
    'xl/worksheets/sheet1.xml':
        '$x<worksheet xmlns="$m"><cols><col min="1" max="8" width="24" customWidth="1"/></cols><sheetData>$rows</sheetData></worksheet>',
  });
}

Uint8List _zip(Map<String, String> files) {
  final body = BytesBuilder(), dir = BytesBuilder();
  Uint8List le(List<(int, int)> v) {
    final b = BytesBuilder();
    for (final (n, size) in v) {
      for (var i = 0; i < size; i++) {
        b.addByte((n >> (8 * i)) & 255);
      }
    }
    return b.toBytes();
  }

  for (final e in files.entries) {
    final name = utf8.encode(e.key), data = utf8.encode(e.value), at = body.length;
    final meta = [(20, 2), (0, 2), (0, 2), (0, 2), (33, 2), (_crc(data), 4), (data.length, 4), (data.length, 4), (name.length, 2), (0, 2)];
    body
      ..add(le([(0x04034b50, 4), ...meta]))
      ..add(name)
      ..add(data);
    dir
      ..add(le([(0x02014b50, 4), (20, 2), ...meta, (0, 2), (0, 2), (0, 2), (0, 4), (at, 4)]))
      ..add(name);
  }
  final size = dir.length, at = body.length;
  body
    ..add(dir.toBytes())
    ..add(le([(0x06054b50, 4), (0, 2), (0, 2), (files.length, 2), (files.length, 2), (size, 4), (at, 4), (0, 2)]));
  return body.toBytes();
}

int _crc(List<int> data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c ^= b;
    for (var k = 0; k < 8; k++) {
      c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
  }
  return c ^ 0xFFFFFFFF;
}
