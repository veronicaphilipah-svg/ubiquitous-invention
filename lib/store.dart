// All shop data and rules. No screens in this file, so it is easy to test,
// and easy to swap for an online database later.
import 'dart:convert';
import 'dart:math';

const categories = <String, String>{
  'meal': 'Mealie meal',
  'oil': 'Cooking oil',
  'veg': 'Vegetables',
  'meat': 'Meat and fish',
  'dairy': 'Milk and eggs',
  'bread': 'Bread',
  'dry': 'Sugar and rice',
  'home': 'Household',
};

const received = 'Received', confirmed = 'Confirmed', preparing = 'Preparing';
const outForDelivery = 'Out for delivery', delivered = 'Delivered', cancelled = 'Cancelled';
const orderFlow = [received, confirmed, preparing, outForDelivery, delivered];
const orderStatuses = [...orderFlow, cancelled];

const paid = 'Paid', pending = 'Pending', failed = 'Failed', cash = 'Cash on Delivery';
const payMethods = ['Airtel Money', 'MTN Mobile Money', cash];

typedef Json = Map<String, dynamic>;

/// A problem with one field of a form: which field, and what to say.
class FieldError {
  const FieldError(this.field, this.message);
  final String field, message;
}

/// Money in Kwacha, like K1,622 or K99.50.
String kwacha(num n) {
  final cents = (n * 100).round();
  final whole = (cents.abs() ~/ 100).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  final rest = cents.abs() % 100;
  return '${cents < 0 ? '-' : ''}K$whole${rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}'}';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
String shortDate(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';
DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
String when(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (dayOf(t) == dayOf(n)) return 'Today, ${clock(t)}';
  if (dayOf(t) == DateTime(n.year, n.month, n.day - 1)) return 'Yesterday, ${clock(t)}';
  return shortDate(t);
}

/// Turns +260 97 111 2222 and 097 111 2222 into 0971112222.
String cleanPhone(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  return d.startsWith('260') && d.length == 12 ? '0${d.substring(3)}' : d;
}

bool validPhone(String s) => RegExp(r'^0[79]\d{8}$').hasMatch(cleanPhone(s));

class Product {
  Product({
    required this.id,
    required this.name,
    required this.size,
    required this.category,
    required this.price,
    required this.stock,
    this.lowAt = 10,
    this.about = '',
    this.picture = '',
    this.active = true,
  });
  final int id;
  String name, size, category, about;
  String picture; // a small photo, stored as base64 text; empty = none yet
  num price;
  int stock, lowAt;
  bool active;

  bool get isLow => stock < lowAt;

  Json toJson() => {
    'id': id, 'name': name, 'size': size, 'category': category, 'price': price, //
    'stock': stock, 'lowAt': lowAt, 'about': about, 'picture': picture, 'active': active,
  };
  factory Product.fromJson(Json j) => Product(
    id: j['id'],
    name: j['name'],
    size: j['size'],
    category: j['category'],
    price: j['price'], //
    stock: j['stock'],
    lowAt: j['lowAt'],
    about: j['about'],
    picture: j['picture'],
    active: j['active'],
  );
}

/// One line of an order. The price is copied, so old orders never change.
class OrderItem {
  const OrderItem(this.productId, this.name, this.size, this.price, this.qty);
  final int productId, qty;
  final String name, size;
  final num price;
  num get amount => price * qty;
  Json toJson() => {'id': productId, 'name': name, 'size': size, 'price': price, 'qty': qty};
  factory OrderItem.fromJson(Json j) => OrderItem(j['id'], j['name'], j['size'], j['price'], j['qty']);
}

class StatusChange {
  const StatusChange(this.status, this.by, this.at);
  final String status, by;
  final DateTime at;
  Json toJson() => {'status': status, 'by': by, 'at': at.toIso8601String()};
  factory StatusChange.fromJson(Json j) => StatusChange(j['status'], j['by'], DateTime.parse(j['at']));
}

class Order {
  Order({
    required this.seq,
    required this.number,
    required this.userId,
    required this.name,
    required this.phone,
    required this.address,
    required this.directions,
    required this.photo,
    required this.items,
    required this.deliveryFee,
    required this.method,
    required this.payment,
    required this.placedAt,
    required this.history,
    this.status = received,
    this.stockTaken = false,
    this.paidAt,
  });
  final int seq, userId;
  final String number, name, phone, address, directions, photo, method;
  final List<OrderItem> items;
  final num deliveryFee;
  final DateTime placedAt;
  final List<StatusChange> history;
  String status, payment;
  bool stockTaken;
  DateTime? paidAt;

  num get subtotal => items.fold(0, (t, i) => t + i.amount);
  num get total => subtotal + deliveryFee;
  int get itemCount => items.fold(0, (t, i) => t + i.qty);
  bool get canMarkPaid => payment != paid && status != cancelled;
  DateTime? timeOf(String s) {
    for (final h in history.reversed) {
      if (h.status == s) return h.at;
    }
    return null;
  }

  Json toJson() => {
    'seq': seq, 'number': number, 'userId': userId, 'name': name, 'phone': phone, 'address': address, //
    'directions': directions, 'photo': photo, 'items': [for (final i in items) i.toJson()], 'deliveryFee': deliveryFee,
    'method': method, 'payment': payment, 'placedAt': placedAt.toIso8601String(), 'status': status,
    'stockTaken': stockTaken, 'paidAt': paidAt?.toIso8601String(), 'history': [for (final h in history) h.toJson()],
  };
  factory Order.fromJson(Json j) => Order(
    seq: j['seq'],
    number: j['number'],
    userId: j['userId'],
    name: j['name'],
    phone: j['phone'],
    address: j['address'], //
    directions: j['directions'],
    photo: j['photo'],
    items: [for (final i in j['items']) OrderItem.fromJson(i)],
    deliveryFee: j['deliveryFee'],
    method: j['method'],
    payment: j['payment'],
    placedAt: DateTime.parse(j['placedAt']),
    status: j['status'],
    stockTaken: j['stockTaken'],
    paidAt: j['paidAt'] == null ? null : DateTime.parse(j['paidAt']),
    history: [for (final h in j['history']) StatusChange.fromJson(h)],
  );
}

class Address {
  Address(this.label, this.address, this.directions, {this.isDefault = false});
  String label, address, directions;
  bool isDefault;
  Json toJson() => {'label': label, 'address': address, 'directions': directions, 'isDefault': isDefault};
  factory Address.fromJson(Json j) => Address(j['label'], j['address'], j['directions'], isDefault: j['isDefault']);
}

class User {
  User({required this.id, required this.name, required this.phone, this.email = '', this.photo = '', List<Address>? addresses, this.seen})
    : addresses = addresses ?? [];
  final int id;
  String name, phone, email, photo;
  final List<Address> addresses;
  DateTime? seen; // when notifications were last opened

  Address? get defaultAddress {
    for (final a in addresses) {
      if (a.isDefault) return a;
    }
    return addresses.isEmpty ? null : addresses.first;
  }

  Json toJson() => {
    'id': id, 'name': name, 'phone': phone, 'email': email, 'photo': photo, //
    'addresses': [for (final a in addresses) a.toJson()], 'seen': seen?.toIso8601String(),
  };
  factory User.fromJson(Json j) => User(
    id: j['id'],
    name: j['name'],
    phone: j['phone'],
    email: j['email'],
    photo: j['photo'], //
    addresses: [for (final a in j['addresses']) Address.fromJson(a)],
    seen: j['seen'] == null ? null : DateTime.parse(j['seen']),
  );
}

class ShopSettings {
  String shopName = 'Day to Day Assistant', phone = '', email = '', address = '', prefix = 'DD-';
  num deliveryFee = 50;
  List<String> methods = [...payMethods];
  Json toJson() => {
    'shopName': shopName, 'phone': phone, 'email': email, 'address': address, //
    'prefix': prefix, 'deliveryFee': deliveryFee, 'methods': methods,
  };
  ShopSettings();
  ShopSettings.fromJson(Json j)
    : shopName = j['shopName'],
      phone = j['phone'],
      email = j['email'],
      address = j['address'],
      prefix = j['prefix'],
      deliveryFee = j['deliveryFee'],
      methods = [for (final m in j['methods']) m as String];
}

class Notice {
  const Notice(this.title, this.text, this.at, this.order);
  final String title, text;
  final DateTime at;
  final Order order;
}

class CustomerSummary {
  CustomerSummary(this.name, this.phone);
  final String name, phone;
  int orders = 0;
  num spent = 0;
  DateTime? last;
}

class Store {
  List<Product> products = _starterProducts();
  List<Order> orders = [];
  List<User> users = [];
  Map<int, int> cart = {}; // product id -> how many
  ShopSettings settings = ShopSettings();
  Set<int> favourites = {}; // product ids
  int nextOrder = 1;
  int? userId;
  bool ownerSide = false; // which side of the app is open
  bool guest = false; // looking around without an account

  Store();

  String encode() => jsonEncode({
    'v': 1, 'products': [for (final p in products) p.toJson()], 'orders': [for (final o in orders) o.toJson()], //
    'users': [for (final u in users) u.toJson()], 'cart': {for (final e in cart.entries) '${e.key}': e.value},
    'favourites': [...favourites],
    'settings': settings.toJson(), 'nextOrder': nextOrder, 'userId': userId, 'ownerSide': ownerSide, 'guest': guest,
  });

  /// Opens saved data. Anything unreadable gives a fresh shop.
  factory Store.decode(String? text) {
    if (text == null) return Store();
    try {
      final j = jsonDecode(text) as Json;
      if (j['v'] != 1) return Store();
      return Store()
        ..products = [for (final p in j['products']) Product.fromJson(p)]
        ..orders = [for (final o in j['orders']) Order.fromJson(o)]
        ..users = [for (final u in j['users']) User.fromJson(u)]
        ..cart = {for (final e in (j['cart'] as Json).entries) int.parse(e.key): e.value as int}
        ..favourites =
            {for (final f in j['favourites'] ?? []) f as int} // older saves have none
        ..settings = ShopSettings.fromJson(j['settings'])
        ..nextOrder = j['nextOrder']
        ..userId = j['userId']
        ..ownerSide = j['ownerSide']
        ..guest = j['guest'];
    } catch (_) {
      return Store();
    }
  }

  // ---- looking things up ----
  Product? product(int id) => products.where((p) => p.id == id).firstOrNull;
  Order? order(int seq) => orders.where((o) => o.seq == seq).firstOrNull;
  User? get user => users.where((u) => u.id == userId).firstOrNull;
  List<Product> get onSale => products.where((p) => p.active).toList();
  List<Order> get newestFirst => [...orders]..sort((a, b) => b.placedAt.compareTo(a.placedAt));
  List<Order> get myOrders => user == null ? [] : newestFirst.where((o) => o.userId == userId).toList();
  List<Product> search(String q) {
    final f = q.trim().toLowerCase();
    return onSale.where((p) => '${p.name} ${categories[p.category]}'.toLowerCase().contains(f)).toList();
  }

  /// Best sellers first; before any orders, the normal list.
  List<Product> get popular {
    final sold = <int, int>{};
    for (final o in orders) {
      for (final i in o.items) {
        sold[i.productId] = (sold[i.productId] ?? 0) + i.qty;
      }
    }
    final list = onSale.where((p) => p.stock > 0).toList();
    final place = {for (final (i, p) in list.indexed) p.id: i};
    list.sort((a, b) {
      final d = (sold[b.id] ?? 0) - (sold[a.id] ?? 0);
      return d != 0 ? d : place[a.id]! - place[b.id]!;
    });
    return list.take(8).toList();
  }

  // ---- cart ----
  List<(Product, int)> get cartLines => [
    for (final e in cart.entries)
      if (product(e.key) case final p? when p.active) (p, e.value),
  ];
  int get cartCount => cartLines.fold(0, (t, l) => t + l.$2);
  num get cartSubtotal => cartLines.fold(0, (t, l) => t + l.$1.price * l.$2);
  num get cartTotal => cartSubtotal + settings.deliveryFee;
  int canAdd(Product p) => max(0, p.stock - (cart[p.id] ?? 0));
  void addToCart(Product p, int qty) {
    final q = min(qty, canAdd(p));
    if (q > 0) cart[p.id] = (cart[p.id] ?? 0) + q;
  }

  /// Takes a product out of the cart. Call the result to put it back in the same place.
  void Function() removeFromCart(Product p) {
    final at = cart.keys.toList().indexOf(p.id), qty = cart.remove(p.id);
    return () {
      if (qty == null || cart.containsKey(p.id)) return;
      final lines = cart.entries.toList()..insert(min(at, cart.length), MapEntry(p.id, qty));
      cart = Map.fromEntries(lines);
    };
  }

  /// Puts an old order's groceries back in the cart, at today's prices.
  /// Returns how many went in, and the names of anything there was not enough of.
  (int, List<String>) orderAgain(Order o) {
    final before = cartCount, short = <String>[];
    for (final i in o.items) {
      final p = product(i.productId), can = p == null || !p.active ? 0 : canAdd(p);
      if (can < i.qty) short.add(i.name);
      if (p != null && can > 0) addToCart(p, i.qty);
    }
    return (cartCount - before, short);
  }

  void toggleFavourite(Product p) => favourites.contains(p.id) ? favourites.remove(p.id) : favourites.add(p.id);
  List<Product> get favouriteProducts => onSale.where((p) => favourites.contains(p.id)).toList();

  /// Sales and order counts for the last seven days, oldest first.
  List<(DateTime, num, int)> lastSevenDays({DateTime? now}) {
    final n = now ?? DateTime.now();
    return [
      for (var back = 6; back >= 0; back--)
        if (DateTime(n.year, n.month, n.day - back) case final d)
          if (orders.where((o) => o.status != cancelled && dayOf(o.placedAt) == d).toList() case final list) (d, salesOf(list), list.length),
    ];
  }

  void setCart(Product p, int qty) => cart[p.id] = qty.clamp(1, max(1, p.stock));

  // ---- accounts ----
  FieldError? _checkPerson(String name, String phone) {
    if (name.trim().isEmpty) return const FieldError('name', 'Enter your full name.');
    if (!validPhone(phone)) return const FieldError('phone', 'Enter a Zambian mobile number with 10 digits, like 097 000 0000.');
    return null;
  }

  FieldError? signUp(String name, String phone, String email) {
    final e = _checkPerson(name, phone);
    if (e != null) return e;
    final p = cleanPhone(phone);
    if (users.any((u) => u.phone == p)) return const FieldError('phone', 'That number already has an account. Log in instead.');
    final id = users.fold(0, (m, u) => max(m, u.id)) + 1;
    users.add(User(id: id, name: name.trim(), phone: p, email: email.trim()));
    userId = id;
    return null;
  }

  FieldError? logIn(String phone) {
    final u = users.where((u) => u.phone == cleanPhone(phone)).firstOrNull;
    if (u == null) return const FieldError('phone', 'No account on this phone uses that number. Create one first.');
    userId = u.id;
    return null;
  }

  FieldError? saveDetails(String name, String phone, String email, String photo) {
    final e = _checkPerson(name, phone);
    if (e != null) return e;
    final u = user!, p = cleanPhone(phone);
    if (users.any((x) => x != u && x.phone == p)) return const FieldError('phone', 'Another account uses that number.');
    u
      ..name = name.trim()
      ..phone = p
      ..email = email.trim()
      ..photo = photo;
    return null;
  }

  FieldError? saveAddress(int? index, String label, String address, String directions) {
    if (label.trim().isEmpty) return const FieldError('label', 'Give this address a name.');
    if (address.trim().isEmpty) return const FieldError('address', 'Enter the address.');
    final list = user!.addresses;
    if (index == null) {
      list.add(Address(label.trim(), address.trim(), directions.trim(), isDefault: list.isEmpty));
    } else {
      list[index]
        ..label = label.trim()
        ..address = address.trim()
        ..directions = directions.trim();
    }
    return null;
  }

  void makeDefault(Address a) {
    for (final x in user!.addresses) {
      x.isDefault = x == a;
    }
  }

  void deleteAddress(Address a) {
    final list = user!.addresses..remove(a);
    if (a.isDefault && list.isNotEmpty) list.first.isDefault = true;
  }

  // ---- orders ----
  (Order?, FieldError?) placeOrder({
    required String name,
    required String phone,
    required String address,
    String directions = '',
    String photo = '',
    required String method,
    bool keepAddress = false,
    DateTime? now,
  }) {
    final e = _checkPerson(name, phone);
    if (e != null) return (null, e);
    if (address.trim().isEmpty) return (null, const FieldError('address', 'Enter the delivery address.'));
    if (!settings.methods.contains(method)) return (null, const FieldError('', 'Choose how to pay.'));
    final lines = cartLines;
    if (lines.isEmpty) return (null, const FieldError('', 'Your cart is empty.'));
    for (final (p, q) in lines) {
      if (p.stock < q) return (null, FieldError('', 'Only ${p.stock} ${p.name} left. Change the quantity in your cart.'));
    }
    final at = now ?? DateTime.now(), seq = nextOrder++, u = user!;
    final o = Order(
      seq: seq,
      number: '${settings.prefix}${seq.toString().padLeft(6, '0')}',
      userId: u.id,
      name: name.trim(),
      phone: cleanPhone(phone),
      address: address.trim(),
      directions: directions.trim(),
      photo: photo,
      items: [for (final (p, q) in lines) OrderItem(p.id, p.name, p.size, p.price, q)],
      deliveryFee: settings.deliveryFee,
      method: method,
      payment: method == cash ? cash : pending,
      placedAt: at,
      history: [StatusChange(received, 'System', at)],
    );
    orders.add(o);
    if (keepAddress && u.addresses.isEmpty) u.addresses.add(Address('Home', address.trim(), directions.trim(), isDefault: true));
    cart = {};
    return (o, null);
  }

  /// Changes an order's status. Stock goes down once the order is confirmed,
  /// and comes back if it is cancelled. Returns a message if it can't be done.
  String? setStatus(Order o, String status, {DateTime? now}) {
    final take = orderFlow.indexOf(status) > 0;
    if (take && !o.stockTaken) {
      for (final i in o.items) {
        final p = product(i.productId);
        if (p != null && p.stock < i.qty) return 'Not enough ${i.name} in stock: ${p.stock} left, ${i.qty} ordered.';
      }
    }
    if (take != o.stockTaken) {
      for (final i in o.items) {
        product(i.productId)?.stock += take ? -i.qty : i.qty;
      }
    }
    o
      ..stockTaken = take
      ..status = status
      ..history.add(StatusChange(status, 'Shop staff', now ?? DateTime.now()));
    return null;
  }

  void markPaid(Order o, {DateTime? now}) => o
    ..payment = paid
    ..paidAt = now ?? DateTime.now();
  void markFailed(Order o) => o.payment = failed;

  List<Notice> get notices {
    String text(String s, String n) => switch (s) {
      confirmed => 'The shop confirmed $n.',
      preparing => 'The shop is packing $n.',
      outForDelivery => '$n is on its way to you.',
      delivered => '$n was delivered.',
      cancelled => '$n was cancelled.',
      _ => '$n is waiting for the shop.',
    };
    return [
      for (final o in myOrders) ...[
        for (final h in o.history.skip(1)) Notice(h.status == confirmed ? 'Order confirmed' : h.status, text(h.status, o.number), h.at, o),
        if (o.paidAt case final at?) Notice('Payment received', '${kwacha(o.total)} for ${o.number}.', at, o),
      ],
    ]..sort((a, b) => b.at.compareTo(a.at));
  }

  int get unread {
    final seen = user?.seen;
    return notices.where((n) => seen == null || n.at.isAfter(seen)).length;
  }

  // ---- shop owner ----
  FieldError? saveProduct(
    Product? old, {
    required String name,
    required String size,
    required String category,
    required String price,
    required String stock,
    required String lowAt,
    required String about,
    required String picture,
    required bool active,
  }) {
    if (name.trim().isEmpty) return const FieldError('name', 'Enter the product name.');
    if (size.trim().isEmpty) return const FieldError('size', 'Enter the size or unit.');
    final pr = num.tryParse(price.trim().replaceAll(',', '.'));
    if (pr == null || !pr.isFinite || pr <= 0) return const FieldError('price', 'Enter a price above 0.');
    final st = int.tryParse(stock.trim()), lo = int.tryParse(lowAt.trim());
    if (st == null || st < 0) return const FieldError('stock', 'Use a whole number, 0 or more.');
    if (lo == null || lo < 0) return const FieldError('low', 'Use a whole number, 0 or more.');
    final p = old ?? Product(id: products.fold(0, (m, x) => max(m, x.id)) + 1, name: '', size: '', category: category, price: 0, stock: 0);
    p
      ..name = name.trim()
      ..size = size.trim()
      ..category = category
      ..price = pr
      ..stock = st
      ..lowAt = lo
      ..about = about.trim()
      ..picture = picture
      ..active = active;
    if (old == null) products.add(p);
    return null;
  }

  FieldError? saveSettings({
    required String shopName,
    required String phone,
    required String email,
    required String address,
    required String fee,
    required String prefix,
    required List<String> methods,
  }) {
    if (shopName.trim().isEmpty) return const FieldError('shop', 'Enter the shop name.');
    final f = num.tryParse(fee.trim().replaceAll(',', '.'));
    if (f == null || !f.isFinite || f < 0) return const FieldError('fee', 'Enter a delivery fee of 0 or more.');
    if (methods.isEmpty) return const FieldError('', 'Keep at least one payment method.');
    settings
      ..shopName = shopName.trim()
      ..phone = phone.trim()
      ..email = email.trim()
      ..address = address.trim()
      ..deliveryFee = f
      ..prefix = prefix.trim()
      ..methods = methods;
    return null;
  }

  static num salesOf(Iterable<Order> list) => list.where((o) => o.status != cancelled).fold(0, (t, o) => t + o.total);

  /// Everyone with an account or an order, biggest spender first.
  List<CustomerSummary> customers([List<Order>? only]) {
    final m = <String, CustomerSummary>{};
    if (only == null) {
      for (final u in users) {
        m[u.phone] = CustomerSummary(u.name, u.phone);
      }
    }
    for (final o in only ?? orders) {
      final c = m.putIfAbsent(o.phone, () => CustomerSummary(o.name, o.phone));
      c.orders++;
      if (o.status != cancelled) c.spent += o.total;
      if (c.last == null || o.placedAt.isAfter(c.last!)) c.last = o.placedAt;
    }
    return m.values.toList()..sort((a, b) => b.spent.compareTo(a.spent));
  }
}

List<Product> _starterProducts() {
  const list = [
    ('Mealie meal', '25 kg bag', 'meal', 320, 42, 'Breakfast mealie meal for nshima and porridge.'),
    ('Mealie meal, small', '10 kg bag', 'meal', 140, 30, 'The same breakfast mealie meal in a smaller bag.'),
    ('Cooking oil', '2 L', 'oil', 95, 36, 'Vegetable oil for everyday frying and cooking.'),
    ('Cooking oil, small', '750 ml', 'oil', 42, 25, 'Vegetable oil in a handy bottle.'),
    ('Tomatoes', '1 kg', 'veg', 30, 30, 'Ripe red tomatoes, good for relish.'),
    ('Onions', '1 kg', 'veg', 35, 28, 'Red onions.'),
    ('Chicken', 'Whole, about 1.5 kg', 'meat', 130, 14, 'Whole chicken, cleaned and frozen.'),
    ('Kapenta', '250 g', 'meat', 65, 19, 'Dried kapenta, ready to fry.'),
    ('Fresh milk', '1 L', 'dairy', 32, 22, 'Full cream milk. Keep it in the fridge.'),
    ('Eggs', 'Tray of 30', 'dairy', 90, 24, 'A full tray of eggs.'),
    ('Bread', 'Loaf', 'bread', 25, 33, 'White loaf.'),
    ('Sugar', '2 kg', 'dry', 62, 40, 'Household sugar.'),
    ('Rice', '2 kg', 'dry', 78, 20, 'Long grain rice.'),
    ('Washing powder', '1 kg', 'home', 58, 23, 'For hand or machine washing.'),
  ];
  return [for (final (i, p) in list.indexed) Product(id: i + 1, name: p.$1, size: p.$2, category: p.$3, price: p.$4, stock: p.$5, about: p.$6)];
}
