import 'package:day_to_day_assistant/reports.dart';
import 'package:day_to_day_assistant/store.dart';
import 'package:flutter_test/flutter_test.dart';

Store shopWithOrder() {
  final s = Store();
  expect(s.signUp('Chanda Mwansa', '+260 97 111 2222', ''), isNull);
  s.addToCart(s.product(1)!, 2);
  s.addToCart(s.product(9)!, 1);
  final (o, e) = s.placeOrder(name: 'Chanda Mwansa', phone: '0971112222', address: 'Plot 12', method: 'Airtel Money', keepAddress: true);
  expect(e, isNull);
  expect(o!.number, 'DD-000001');
  return s;
}

void main() {
  test('a new shop has products but no orders or sales', () {
    final s = Store();
    expect(s.products.length, 14);
    expect(s.orders, isEmpty);
    expect(s.customers(), isEmpty);
    expect(s.products.every((p) => p.picture.isEmpty), isTrue);
  });

  test('money and phone numbers', () {
    expect(kwacha(1622), 'K1,622');
    expect(kwacha(99.5), 'K99.50');
    expect(kwacha(1234567), 'K1,234,567');
    expect(kwacha(0), 'K0');
    expect(cleanPhone('+260 97 111 2222'), '0971112222');
    expect(validPhone('123'), isFalse);
    expect(Store().signUp('', '0971112222', '')!.field, 'name');
    expect(Store().signUp('A', '12', '')!.field, 'phone');
  });

  test('cart cannot go above stock', () {
    final s = Store(), eggs = s.product(10)!;
    s.addToCart(eggs, 500);
    expect(s.cart[10], eggs.stock);
    expect(s.canAdd(eggs), 0);
  });

  test('placing an order', () {
    final s = shopWithOrder(), o = s.orders.single;
    expect(o.subtotal, 672);
    expect(o.total, 722);
    expect(o.status, received);
    expect(o.payment, pending);
    expect(s.cart, isEmpty);
    expect(s.user!.defaultAddress!.address, 'Plot 12');
    expect(s.product(1)!.stock, 42); // not taken until confirmed
  });

  test('stock goes down on confirm, once, and back on cancel', () {
    final s = shopWithOrder(), o = s.orders.single;
    expect(s.setStatus(o, confirmed), isNull);
    expect(s.product(1)!.stock, 40);
    s.setStatus(o, preparing);
    expect(s.product(1)!.stock, 40);
    s.setStatus(o, cancelled);
    expect(s.product(1)!.stock, 42);
    s.product(1)!.stock = 1;
    expect(s.setStatus(o, confirmed), contains('Not enough Mealie meal'));
    expect(s.product(9)!.stock, 22);
    expect(o.status, cancelled);
  });

  test('old orders keep their price', () {
    final s = shopWithOrder(), p = s.product(1)!;
    s.saveProduct(p, name: p.name, size: p.size, category: p.category, price: '999', stock: '42', lowAt: '10', about: '', picture: '', active: true);
    expect(p.price, 999);
    expect(s.orders.single.total, 722);
  });

  test('everything survives saving and opening again', () {
    final s = shopWithOrder();
    s.setStatus(s.orders.single, confirmed);
    s.markPaid(s.orders.single);
    final t = Store.decode(s.encode());
    expect(t.encode(), s.encode());
    expect(t.user!.name, 'Chanda Mwansa');
    expect(t.notices.length, 2);
    expect(t.unread, 2);
    expect(Store.decode('broken').products.length, 14);
  });

  test('order again, favourites and undo', () {
    final s = shopWithOrder(), o = s.orders.single;
    s.product(9)!.active = false;
    s.product(1)!.stock = 1;
    final (added, short) = s.orderAgain(o);
    expect(added, 1);
    expect(short, ['Mealie meal', 'Fresh milk']);
    s.addToCart(s.product(5)!, 3);
    s.addToCart(s.product(6)!, 1);
    final undo = s.removeFromCart(s.product(5)!);
    expect(s.cart.keys, [1, 6]);
    undo();
    undo();
    expect(s.cart.keys, [1, 5, 6]);
    expect(s.cart[5], 3);
    s.toggleFavourite(s.product(5)!);
    expect(Store.decode(s.encode()).favouriteProducts.single.name, 'Tomatoes');
    final old = s.encode().replaceFirst('"favourites":[5],', ''); // saved before favourites existed
    expect(Store.decode(old).orders.length, 1);
  });

  test('sales for the last seven days', () {
    final s = shopWithOrder(), now = DateTime.now();
    expect(s.lastSevenDays().length, 7);
    expect(s.lastSevenDays().last, (dayOf(now), 722, 1));
    expect(s.lastSevenDays(now: DateTime(now.year, now.month, now.day + 7)).every((d) => d.$2 == 0), isTrue);
    s.setStatus(s.orders.single, cancelled);
    expect(s.lastSevenDays().last.$2, 0);
  });

  test('reports', () {
    final s = shopWithOrder();
    final (a, b) = periodDays('This week', DateTime.now());
    for (final type in reportTypes) {
      final r = buildReport(s, type, a, b);
      expect(r.rows.every((x) => x.length == r.heads.length), isTrue);
      expect(String.fromCharCodes(reportPdf(r).take(8)), '%PDF-1.4');
      expect(reportExcel(r).take(2), [80, 75]);
    }
    expect(buildReport(s, 'Sales', a, b).totals.last.$2, 722);
    s.setStatus(s.orders.single, cancelled);
    expect(buildReport(s, 'Orders', a, b).totals.last.$2, 0);
    expect(periodDays('Yesterday', DateTime(2027, 1, 1)).$1, DateTime(2026, 12, 31));
    expect(periodDays('This week', DateTime(2026, 12, 27)).$1, DateTime(2026, 12, 21));
  });
}
