// Everything the shop owner sees.
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'customer.dart' show Tick;
import 'main.dart';
import 'reports.dart';
import 'store.dart';
import 'ui.dart';

const _pages = [
  ('Dashboard', Icons.home_outlined),
  ('Orders', Icons.receipt_long_outlined),
  ('Products', Icons.inventory_2_outlined),
  ('Inventory', Icons.bar_chart),
  ('Customers', Icons.people_outline),
  ('Payments', Icons.payments_outlined),
  ('Reports', Icons.description_outlined),
  ('Settings', Icons.settings_outlined),
];

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int page = 0;
  String orderFilter = 'All', orderSearch = '', payFilter = 'All', find = '';

  void go(int p, {String? status, String? search}) => setState(() {
    page = p;
    find = '';
    orderFilter = status ?? 'All';
    orderSearch = search ?? '';
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: page == 0,
    onPopInvokedWithResult: (done, _) {
      if (!done) go(0);
    },
    child: Live(
      (_) => switch (page) {
        0 => _dashboard(),
        1 => _orders(),
        2 => _products(),
        3 => _inventory(),
        4 => _customers(),
        5 => _payments(),
        6 => ReportsPage(drawer: _menu()),
        _ => SettingsPage(drawer: _menu()),
      },
    ),
  );

  Widget _menu() {
    final fresh = shop.orders.where((o) => o.status == received).length;
    return Drawer(
      backgroundColor: ink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 18, 12, 12),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                  child: Row(
                    children: [
                      const Rosette(44, disc: blue),
                      const SizedBox(width: 12),
                      Expanded(child: title(shop.settings.shopName, size: 19, color: Colors.white)),
                    ],
                  ),
                ),
                for (final (i, (name, icon)) in _pages.indexed) _item(name, icon, i == page, () => go(i), badge: i == 1 ? fresh : 0),
                const Divider(color: Color(0xFF27315C)),
                _item('Customer side', Icons.shopping_basket_outlined, false, () => switchSide(context, owner: false)),
              ],
            ),
          ),
          SizedBox(height: 44 + MediaQuery.paddingOf(context).bottom, child: const Cloth(tile: 44)),
        ],
      ),
    );
  }

  Widget _item(String name, IconData icon, bool on, VoidCallback tap, {int badge = 0}) => ListTile(
    selected: on,
    selectedTileColor: Colors.white,
    selectedColor: ink,
    textColor: pale,
    iconColor: pale,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    leading: Icon(icon),
    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
    trailing: badge > 0 ? Badge(label: Text('$badge'), backgroundColor: orange, textColor: ink) : null,
    onTap: () {
      Navigator.of(context).pop(); // closes the menu
      tap();
    },
  );

  Widget _dashboard() {
    final now = DateTime.now(), today = shop.orders.where((o) => dayOf(o.placedAt) == dayOf(now)).toList();
    final fresh = shop.orders.where((o) => o.status == received).length;
    final low = shop.onSale.where((p) => p.isLow).toList(), bare = shop.onSale.where((p) => p.picture.isEmpty).length;
    int count(bool Function(Order) f) => today.where(f).length;
    return Screen('Today', drawer: _menu(), [
      if (fresh > 0) Btn(fresh == 1 ? 'See 1 new order' : 'See $fresh new orders', () => go(1, status: received)),
      Panel(
        [
          const Text(
            'Total sales',
            style: TextStyle(color: pale, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          title(kwacha(Store.salesOf(today)), size: 48, color: Colors.white, weight: FontWeight.w800),
          small('Cancelled orders not counted', color: pale),
        ],
        color: blue,
        gap: 4,
        padding: const EdgeInsets.all(20),
      ),
      Panel([
        for (final pair in [
          [('Total orders', today.length), ('Paid', count((o) => o.payment == paid))],
          [('Pending', count((o) => o.payment == pending)), ('Delivered', count((o) => o.status == delivered))],
        ])
          Row(
            children: [
              for (final (name, n) in pair)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      small(name),
                      title('$n', size: 34, weight: FontWeight.w800),
                    ],
                  ),
                ),
            ],
          ),
      ]),
      const WeekChart(),
      if (low.isNotEmpty)
        Tip(
          '${low.length == 1 ? '1 product needs' : '${low.length} products need'} restocking: ${low.map((p) => p.name).join(', ')}.',
          action: 'Open inventory',
          onTap: () => go(3),
        ),
      if (bare > 0)
        Tip(
          '${bare == 1 ? '1 product has' : '$bare products have'} no picture yet. Add your own photos so customers see what they are buying.',
          action: 'Add pictures',
          onTap: () => go(2),
          bg: sky,
          fg: ink,
        ),
      title('Recent orders'),
      if (shop.orders.isEmpty) const Empty('No orders yet', text: 'Orders appear here as soon as a customer places one.'),
      for (final o in shop.newestFirst.take(5)) _orderCard(o),
    ]);
  }

  Widget _orderCard(Order o) => Panel([
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [strong(o.number, size: 17), small('${o.name}\n${when(o.placedAt)}')]),
        ),
        strong(kwacha(o.total), size: 18.5),
      ],
    ),
    Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [Tag.status(o.status), PayTag(o.payment)],
    ),
  ], onTap: () => open(context, AdminOrderPage(o.seq)));

  Widget _search(String hint, String now, ValueChanged<String> f) => TextFormField(
    key: ValueKey('$page'),
    initialValue: now,
    onChanged: (v) => setState(() => f(v)),
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search, color: muted),
    ),
  );

  Widget _orders() {
    final q = orderSearch.trim().toLowerCase();
    final list = shop.newestFirst.where(
      (o) => (orderFilter == 'All' || o.status == orderFilter) && '${o.number} ${o.name} ${o.phone}'.toLowerCase().contains(q),
    );
    return Screen('Orders', drawer: _menu(), [
      _search('Search order, name or phone', orderSearch, (v) => orderSearch = v),
      Pills(const ['All', ...orderStatuses], orderFilter, (v) => setState(() => orderFilter = v)),
      if (list.isEmpty) Empty(shop.orders.isEmpty ? 'No orders yet' : 'No orders match'),
      for (final o in list) _orderCard(o),
    ]);
  }

  Widget _products() {
    final q = find.trim().toLowerCase();
    final list = shop.products.where((p) => '${p.name} ${categories[p.category]}'.toLowerCase().contains(q));
    return Screen('Products', drawer: _menu(), [
      Btn('Add product', () => open(context, const EditProductPage(null)), icon: Icons.add),
      _search('Search products', find, (v) => find = v),
      if (list.isEmpty) const Empty('No products match'),
      for (final p in list)
        Panel([
          Row(
            children: [
              Pic(p.picture, width: 72, height: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [strong(p.name), small('${p.size}, ${kwacha(p.price)}\n${p.stock} in stock')],
                ),
              ),
              if (!p.active) const Tag('Hidden', bg: Color(0xFFE9EBF3), fg: Color(0xFF38426A)),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              LinkBtn(p.picture.isEmpty ? 'Add picture' : 'Change picture', () async {
                final x = await choosePhoto(context);
                if (x == null) return;
                p.picture = x;
                app.changed();
                if (mounted) say(context, 'Picture saved for ${p.name}');
              }, icon: Icons.photo_camera_outlined),
              LinkBtn('Edit', () => open(context, EditProductPage(p)), icon: Icons.edit_outlined),
            ],
          ),
        ], gap: 4),
    ]);
  }

  Widget _inventory() {
    final list = [...shop.products]..sort((a, b) => a.stock.compareTo(b.stock));
    return Screen('Inventory', drawer: _menu(), [
      for (final p in list)
        Panel([
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [strong(p.name), small('${p.size}. Alert below ${p.lowAt}')]),
              ),
              title('${p.stock}', size: 27, weight: FontWeight.w800),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (p.stock / 50).clamp(0, 1),
              minHeight: 10,
              color: p.isLow ? const Color(0xFFC96A00) : blue,
              backgroundColor: const Color(0xFFE3E6F0),
            ),
          ),
          Row(children: [Tag.stock(p), const Spacer(), LinkBtn('Update stock', () => _stock(p))]),
        ], gap: 10),
    ]);
  }

  Future<void> _stock(Product p) async {
    final n = await showDialog<int>(context: context, builder: (_) => _StockDialog(p));
    if (n == null) return;
    p.stock = n;
    app.changed();
    if (mounted) say(context, '${p.name}: $n in stock');
  }

  Widget _customers() {
    final q = find.trim().toLowerCase(), all = shop.customers();
    final list = all.where((c) => '${c.name} ${c.phone}'.toLowerCase().contains(q));
    return Screen('Customers', drawer: _menu(), [
      _search('Search name or phone', find, (v) => find = v),
      if (list.isEmpty) Empty(all.isEmpty ? 'No customers yet' : 'No customers match'),
      for (final c in list)
        Panel([
          Row(
            children: [
              Avatar(c.name, ''),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    strong(c.name),
                    small('${c.phone}\n${c.orders} ${c.orders == 1 ? 'order' : 'orders'}${c.last == null ? '' : ', last ${when(c.last!)}'}'),
                  ],
                ),
              ),
              strong(kwacha(c.spent), size: 18),
            ],
          ),
        ], onTap: c.orders == 0 ? null : () => go(1, search: c.phone)),
    ]);
  }

  Widget _payments() {
    final list = shop.newestFirst.where((o) => payFilter == 'All' || o.payment == payFilter);
    return Screen('Payments', drawer: _menu(), [
      Pills(
        const ['All', pending, cash, paid, failed],
        payFilter,
        (v) => setState(() => payFilter = v),
        label: (v) => '$v (${v == 'All' ? shop.orders.length : shop.orders.where((o) => o.payment == v).length})',
      ),
      if (list.isEmpty) Empty(shop.orders.isEmpty ? 'No payments yet' : 'No payments here'),
      for (final o in list)
        Panel(
          [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [strong(o.number), small('${o.name}\n${o.method}')]),
                ),
                strong(kwacha(o.total), size: 18.5),
              ],
            ),
            PayTag(o.payment),
            if (o.paidAt != null) small('Paid ${when(o.paidAt!)}'),
            if (o.canMarkPaid) PaymentButtons(o),
          ],
          onTap: () => open(context, AdminOrderPage(o.seq)),
          gap: 8,
        ),
    ]);
  }
}

/// Sales for the last seven days. Tap a day to read it.
class WeekChart extends StatefulWidget {
  const WeekChart({super.key});
  @override
  State<WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends State<WeekChart> {
  int picked = 6;
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _tall = 110.0;

  @override
  Widget build(BuildContext context) => Live((_) {
    final week = shop.lastSevenDays(), most = week.fold<num>(0, (m, d) => d.$2 > m ? d.$2 : m);
    final (date, sales, count) = week[picked];
    String name(int i) => i == 6 ? 'Today' : shortDate(week[i].$1);
    return Panel([
      title('Last 7 days'),
      if (most == 0)
        small('Sales appear here after the first order.')
      else ...[
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          children: [
            title(kwacha(sales), size: 27, weight: FontWeight.w800),
            small('${picked == 6 ? 'Today' : shortDate(date)}, $count ${count == 1 ? 'order' : 'orders'}'),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, d) in week.indexed)
              Expanded(
                child: Semantics(
                  container: true,
                  button: true,
                  selected: i == picked,
                  label: '${name(i)}: ${kwacha(d.$2)}, ${d.$3} ${d.$3 == 1 ? 'order' : 'orders'}',
                  excludeSemantics: true,
                  onTap: () => setState(() => picked = i),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => picked = i),
                    child: Column(
                      children: [
                        Container(
                          height: _tall,
                          alignment: Alignment.bottomCenter,
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: line)),
                          ),
                          child: TweenAnimationBuilder(
                            tween: Tween(begin: 0.0, end: d.$2 / most),
                            duration: motion(context, 500),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => Container(
                              width: 24,
                              height: d.$2 == 0 ? 0 : (_tall * v).clamp(3, _tall),
                              decoration: BoxDecoration(
                                color: i == picked ? blue : const Color(0xFF8197EE),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _days[d.$1.weekday - 1],
                            style: TextStyle(fontSize: 13.5, color: i == picked ? ink : muted, fontWeight: i == picked ? FontWeight.w700 : FontWeight.w400),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ]);
  });
}

class _StockDialog extends StatefulWidget {
  const _StockDialog(this.product);
  final Product product;
  @override
  State<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends State<_StockDialog> {
  late final text = TextEditingController(text: '${widget.product.stock}');
  String? error;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void save() {
    final n = int.tryParse(text.text.trim());
    if (n == null || n < 0) {
      setState(() => error = 'Enter a whole number, 0 or more.');
    } else {
      Navigator.of(context).pop(n);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    title: title(widget.product.name),
    content: TextField(
      controller: text,
      autofocus: true,
      keyboardType: TextInputType.number,
      onSubmitted: (_) => save(),
      decoration: InputDecoration(labelText: 'In stock now', errorText: error),
    ),
    actions: [LinkBtn('Cancel', () => Navigator.of(context).pop()), Btn('Save', save, wide: false, height: 46)],
  );
}

class PaymentButtons extends StatelessWidget {
  const PaymentButtons(this.order, {super.key});
  final Order order;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      Btn(
        'Mark as paid',
        () {
          shop.markPaid(order);
          app.changed();
          say(context, '${order.number} marked as paid');
        },
        wide: false,
        height: 46,
        kind: Kind.light,
      ),
      if (order.payment == pending)
        LinkBtn('Payment failed', () {
          shop.markFailed(order);
          app.changed();
          say(context, 'Payment for ${order.number} marked as failed');
        }, color: red),
    ],
  );
}

class AdminOrderPage extends StatefulWidget {
  const AdminOrderPage(this.seq, {super.key});
  final int seq;
  @override
  State<AdminOrderPage> createState() => _AdminOrderPageState();
}

class _AdminOrderPageState extends State<AdminOrderPage> {
  String? pick;
  @override
  Widget build(BuildContext context) => Live((_) {
    final o = shop.order(widget.seq);
    if (o == null) return const Screen('Order', [Empty('Order not found')]);
    final s = pick ?? o.status;
    return Screen(o.number, [
      Panel([
        Row(
          children: [
            Expanded(child: title('Order status')),
            Tag.status(o.status),
          ],
        ),
        Pills(orderStatuses, s, (v) => setState(() => pick = v)),
        small('Stock goes down when an order is confirmed, and comes back if it is cancelled.'),
        Btn(
          s == o.status ? 'Saved' : 'Save status',
          s == o.status
              ? null
              : () {
                  final problem = shop.setStatus(o, s);
                  if (problem == null) {
                    pick = null;
                    app.changed();
                  }
                  say(context, problem ?? '${o.number} is now ${o.status}');
                },
        ),
      ]),
      Panel([
        Row(
          children: [
            Expanded(child: title('Payment')),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: PayTag(o.payment)),
            ),
          ],
        ),
        Pair('Method', o.method),
        Pair('Amount', kwacha(o.total)),
        if (o.paidAt != null) Pair('Paid at', when(o.paidAt!)),
        if (o.canMarkPaid) PaymentButtons(o),
      ]),
      Panel([
        title('Customer'),
        strong(o.name),
        Text(o.phone, style: const TextStyle(fontSize: 16)),
        Text(o.address, style: const TextStyle(fontSize: 16)),
        if (o.directions.isNotEmpty) small(o.directions),
        if (o.photo.isNotEmpty) Pic(o.photo, height: 180, width: double.infinity),
      ], gap: 6),
      Panel([
        title('Items'),
        for (final i in o.items)
          Row(
            children: [
              Pic(shop.product(i.productId)?.picture ?? '', width: 48, height: 48, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [strong(i.name), small('${i.size}, ${i.qty} x ${kwacha(i.price)}')]),
              ),
              strong(kwacha(i.amount)),
            ],
          ),
        const Divider(height: 1, color: line),
        Pair('Subtotal', kwacha(o.subtotal)),
        Pair('Delivery fee', kwacha(o.deliveryFee)),
        Pair('Total', kwacha(o.total), big: true),
      ]),
      Panel([title('Status history'), for (final h in o.history.reversed) Pair('${h.status}, by ${h.by}', when(h.at))]),
    ]);
  });
}

class EditProductPage extends StatefulWidget {
  const EditProductPage(this.product, {super.key});
  final Product? product;
  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  late final p = widget.product;
  late String category = p?.category ?? 'meal', picture = p?.picture ?? '';
  late bool active = p?.active ?? true;
  @override
  Widget build(BuildContext context) => FormBox(
    {
      'name': p?.name ?? '',
      'size': p?.size ?? '',
      'price': '${p?.price ?? ''}',
      'stock': '${p?.stock ?? 0}',
      'low': '${p?.lowAt ?? 10}',
      'about': p?.about ?? '',
    },
    (context, f) => Screen(p == null ? 'Add product' : 'Edit product', [
      Pic(picture, height: 220, width: double.infinity, radius: 22, words: true),
      Btn(
        picture.isEmpty ? 'Add picture' : 'Change picture',
        () async {
          final x = await choosePhoto(context);
          if (x != null && mounted) setState(() => picture = x);
        },
        kind: Kind.light,
        icon: Icons.photo_camera_outlined,
      ),
      f.field('name', 'Product name', must: true),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Category', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            initialValue: category,
            isExpanded: true,
            items: [for (final e in categories.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => category = v ?? category,
          ),
        ],
      ),
      f.field('size', 'Size or unit', must: true, hint: '1 kg'),
      f.field(
        'price',
        'Price (K)',
        must: true,
        type: const TextInputType.numberWithOptions(decimal: true),
        help: 'Old orders keep the price they were placed at.',
      ),
      f.field('stock', 'Stock quantity', type: TextInputType.number),
      f.field('low', 'Low-stock alert below', type: TextInputType.number),
      f.field('about', 'Description', lines: 3),
      Tick('Customers can see this product', active, (v) => setState(() => active = v)),
      Btn('Save product', () {
        final e = shop.saveProduct(
          p,
          name: f['name'],
          size: f['size'],
          category: category,
          price: f['price'],
          stock: f['stock'],
          lowAt: f['low'],
          about: f['about'],
          picture: picture,
          active: active,
        );
        f.ok(e);
        if (e != null) return say(context, e.message);
        app.changed();
        say(context, '${f['name'].trim()} saved');
        Navigator.of(context).pop();
      }),
    ]),
  );
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, this.drawer});
  final Widget? drawer;
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String period = 'Today', type = 'Orders';
  DateTimeRange? custom;
  Report? report;

  Future<void> _dates() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 3), lastDate: now, initialDateRange: custom);
    if (r != null && mounted) setState(() => custom = r);
  }

  Future<void> _send(String ext, String mime, Uint8List bytes) async {
    try {
      final f = File('${(await getTemporaryDirectory()).path}/${report!.fileName(DateTime.now())}.$ext');
      await f.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: mime)],
          subject: report!.title,
        ),
      );
    } catch (_) {
      if (mounted) say(context, 'The file could not be made. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    return Screen('Reports', drawer: widget.drawer, [
      Panel([
        title('Period'),
        Pills(reportPeriods, period, (v) {
          setState(() => period = v);
          if (v == reportPeriods.last) _dates();
        }),
        if (period == reportPeriods.last)
          Btn(
            custom == null ? 'Choose dates' : '${shortDate(custom!.start)} to ${shortDate(custom!.end)}',
            _dates,
            kind: Kind.light,
            icon: Icons.calendar_month_outlined,
          ),
        const SizedBox(height: 2),
        title('Report type'),
        Pills(reportTypes, type, (v) => setState(() => type = v)),
        Btn('Generate report', () {
          if (period == reportPeriods.last && custom == null) return say(context, 'Choose the dates first.');
          final (a, b) = period == reportPeriods.last ? (custom!.start, custom!.end) : periodDays(period, DateTime.now());
          setState(() => report = buildReport(shop, type, a, b));
        }),
      ]),
      if (r != null)
        Panel([
          title(r.title, size: 24),
          small(r.sub),
          if (r.rows.isEmpty)
            const Empty('Nothing in this period')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 22,
                horizontalMargin: 0,
                headingTextStyle: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w600, color: muted, fontSize: 14),
                dataTextStyle: const TextStyle(fontFamily: 'Figtree', color: ink, fontSize: 15),
                columns: [for (final h in r.heads) DataColumn(label: Text(h))],
                rows: [
                  for (final x in r.rows.take(100)) DataRow(cells: [for (final (i, c) in x.indexed) DataCell(Text(r.cell(i, c)))]),
                ],
              ),
            ),
          if (r.rows.length > 100) small('Showing the first 100 of ${r.rows.length}. The files have them all.'),
          const Divider(height: 1, color: ink),
          for (final (name, v, money) in r.totals) Pair(name, money ? kwacha(v) : '$v'),
          Btn('Share PDF', () => _send('pdf', 'application/pdf', reportPdf(r)), kind: Kind.blue, icon: Icons.picture_as_pdf_outlined),
          Btn(
            'Share Excel',
            () => _send('xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', reportExcel(r)),
            kind: Kind.light,
            icon: Icons.table_chart_outlined,
          ),
        ]),
    ]);
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.drawer});
  final Widget? drawer;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late List<String> methods = [...shop.settings.methods];

  Future<void> _reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        title: title('Start the trial again?'),
        content: const Text('This deletes every order, account, picture and change on this phone. It cannot be undone.'),
        actions: [
          LinkBtn('Keep my data', () => Navigator.of(c).pop(false)),
          LinkBtn('Delete everything', () => Navigator.of(c).pop(true), color: red),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    app.startAgain();
    say(context, 'The shop is fresh again');
  }

  @override
  Widget build(BuildContext context) {
    final s = shop.settings;
    return FormBox(
      key: ObjectKey(s),
      {'shop': s.shopName, 'phone': s.phone, 'email': s.email, 'address': s.address, 'fee': '${s.deliveryFee}', 'prefix': s.prefix},
      (context, f) => Screen('Settings', drawer: widget.drawer, [
        Panel([
          title('Shop details'),
          f.field('shop', 'Shop name', must: true),
          f.field('phone', 'Phone', hint: 'Shown to customers', type: TextInputType.phone),
          f.field('email', 'Email', type: TextInputType.emailAddress),
          f.field('address', 'Address'),
        ]),
        Panel([
          title('Delivery and orders'),
          f.field('fee', 'Delivery fee (K)', type: const TextInputType.numberWithOptions(decimal: true), help: 'Added to every order.'),
          f.field('prefix', 'Order number prefix', type: TextInputType.text, help: 'Next order: ${s.prefix}${shop.nextOrder.toString().padLeft(6, '0')}'),
          title('Payment methods'),
          for (final m in payMethods)
            Tick(
              m,
              methods.contains(m),
              (v) => setState(
                () => methods = [
                  for (final x in payMethods)
                    if (x == m ? v : methods.contains(x)) x,
                ],
              ),
            ),
          Btn('Save settings', () {
            final e = shop.saveSettings(
              shopName: f['shop'],
              phone: f['phone'],
              email: f['email'],
              address: f['address'],
              fee: f['fee'],
              prefix: f['prefix'],
              methods: methods,
            );
            f.ok(e);
            if (e == null) app.changed();
            say(context, e?.message ?? 'Settings saved');
          }),
        ]),
        Btn('Start the trial again', _reset, kind: Kind.danger, icon: Icons.restart_alt),
      ]),
    );
  }
}
