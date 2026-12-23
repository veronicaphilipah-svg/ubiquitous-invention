// Everything the customer sees.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'admin.dart';
import 'main.dart';
import 'store.dart';
import 'ui.dart';

// ---- getting in ----
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: blue,
    body: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 200, minWidth: double.infinity),
                    child: const Cloth(tile: 130),
                  ),
                ),
                Middle(
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 28, 24, 16 + MediaQuery.paddingOf(context).bottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        title(shop.settings.shopName, size: 46, color: Colors.white, weight: FontWeight.w800),
                        const SizedBox(height: 12),
                        const Text('Making everyday life easier.', style: TextStyle(color: pale, fontSize: 18.5)),
                        const SizedBox(height: 28),
                        Btn('Get started', () => open(context, const SignUpPage())),
                        const SizedBox(height: 10),
                        Btn('Log in', () => open(context, const LogInPage()), kind: Kind.light),
                        const SizedBox(height: 6),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          children: [
                            LinkBtn('Look around first', () {
                              shop.guest = true;
                              app.changed();
                            }, color: Colors.white),
                            LinkBtn('I am the shop owner', () => switchSide(context, owner: true), color: Colors.white),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

const _noPassword = 'This trial has no passwords. Your details stay on this phone and are not sent anywhere.';

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});
  @override
  Widget build(BuildContext context) => FormBox(
    const {},
    (context, f) => Screen('Create your account', [
      f.field('name', 'Full name', must: true, type: TextInputType.name),
      f.field('phone', 'Phone number', must: true, hint: '097 000 0000', type: TextInputType.phone, help: 'Needed for delivery. You log in with this number.'),
      f.field('email', 'Email (optional)', type: TextInputType.emailAddress),
      small(_noPassword),
      Btn('Create account', () {
        if (f.ok(shop.signUp(f['name'], f['phone'], f['email']))) _entered(context);
      }),
      LinkBtn('I already have an account', () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LogInPage()))),
    ]),
  );
}

class LogInPage extends StatelessWidget {
  const LogInPage({super.key});
  @override
  Widget build(BuildContext context) => FormBox(
    const {},
    (context, f) => Screen('Welcome back', [
      f.field('phone', 'Phone number', must: true, hint: '097 000 0000', type: TextInputType.phone),
      small('This trial has no passwords. Use the number you signed up with on this phone.'),
      Btn('Log in', () {
        if (f.ok(shop.logIn(f['phone']))) _entered(context);
      }),
      LinkBtn('Create an account', () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SignUpPage()))),
    ]),
  );
}

void _entered(BuildContext context) {
  app.changed();
  Navigator.of(context).pop();
}

/// Shown where an account is needed.
class NeedAccount extends StatelessWidget {
  const NeedAccount(this.why, {super.key});
  final String why;
  @override
  Widget build(BuildContext context) => Panel([
    Empty(
      why,
      actions: [
        Btn('Create account', () => open(context, const SignUpPage())),
        Btn('Log in', () => open(context, const LogInPage()), kind: Kind.light),
      ],
    ),
  ]);
}

// ---- the four tabs ----
class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: tab == 0,
    onPopInvokedWithResult: (done, _) {
      if (!done) setState(() => tab = 0);
    },
    child: Scaffold(
      body: [HomeTab(onCategories: () => setState(() => tab = 1)), const CategoriesTab(), const OrdersTab(), const ProfileTab()][tab],
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tab < 2) const CartBar(safe: false),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.grid_view), label: 'Categories'),
              NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
              NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Counted extends StatelessWidget {
  const _Counted(this.icon, this.count, this.tip, this.onTap, {this.color});
  final IconData icon;
  final int count;
  final String tip;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: tip,
    color: color,
    icon: Bump(
      count,
      child: Badge(isLabelVisible: count > 0, label: Text('$count'), backgroundColor: orange, textColor: ink, child: Icon(icon, size: 26)),
    ),
  );
}

class CartIcon extends StatelessWidget {
  const CartIcon({super.key, this.color});
  final Color? color;
  @override
  Widget build(BuildContext context) =>
      Live((_) => _Counted(Icons.shopping_cart_outlined, shop.cartCount, 'Cart', () => open(context, const CartPage()), color: color));
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onCategories});
  final VoidCallback onCategories;
  @override
  Widget build(BuildContext context) => Live(
    (_) => ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: blue,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
          ),
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 8, 18),
          child: Middle(
            Column(
              children: [
                Row(
                  children: [
                    const Rosette(42),
                    const SizedBox(width: 10),
                    Expanded(child: title(shop.settings.shopName, size: 19, color: Colors.white)),
                    _Counted(Icons.notifications_none, shop.unread, 'Notifications', () => open(context, const NoticesPage()), color: Colors.white),
                    const CartIcon(color: Colors.white),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    child: Semantics(
                      container: true,
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () => open(context, const SearchPage()),
                        child: const Padding(
                          padding: EdgeInsets.all(13),
                          child: Row(
                            children: [
                              Icon(Icons.search, color: muted),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Search for groceries', style: TextStyle(color: muted, fontSize: 16)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Middle(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: spaced([
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: ColoredBox(
                    color: ink,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: spaced([
                                  title('Groceries at your door', size: 27, color: Colors.white),
                                  small('Delivery is ${kwacha(shop.settings.deliveryFee)} on every order.', color: pale),
                                  Btn('Start shopping', onCategories, wide: false, height: 46),
                                ], 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 108, child: Cloth(tile: 108)),
                        ],
                      ),
                    ),
                  ),
                ),
                if (shop.myOrders.firstOrNull case final o?)
                  Panel([
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              strong('Same as last time?'),
                              small('${o.itemCount} ${o.itemCount == 1 ? 'item' : 'items'} from ${when(o.placedAt).toLowerCase()}'),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Btn('Order again', () => orderAgain(context, o), wide: false, height: 46),
                      ],
                    ),
                  ]),
                title('Categories'),
                const CategoryGrid(),
                if (shop.favouriteProducts case final fav when fav.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(child: title('Your favourites')),
                      if (fav.length > 3) LinkBtn('See all', () => open(context, const FavouritesPage())),
                    ],
                  ),
                  for (final p in fav.take(3)) ProductRow(p, key: ValueKey(p.id)),
                ],
                title(shop.orders.isEmpty ? 'Our products' : 'Popular'),
                for (final p in shop.popular)
                  if (!shop.favourites.contains(p.id)) ProductRow(p, key: ValueKey(p.id)),
              ], 13),
            ),
          ),
        ),
      ],
    ),
  );
}

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final n = box.maxWidth > 560 ? 4 : 2, w = (box.maxWidth - (n - 1) * 10) / n;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final e in categories.entries)
            SizedBox(
              width: w,
              child: Panel(
                [
                  Row(
                    children: [
                      if (shop.onSale.where((p) => p.category == e.key && p.picture.isNotEmpty).firstOrNull case final p?) ...[
                        Pic(p.picture, width: 44, height: 44, radius: 11),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Align(alignment: Alignment.centerLeft, child: strong(e.value, size: 15.5)),
                        ),
                      ),
                    ],
                  ),
                ],
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                onTap: () => open(context, CategoryPage(e.key)),
              ),
            ),
        ],
      );
    },
  );
}

class ProductRow extends StatefulWidget {
  const ProductRow(this.product, {super.key});
  final Product product;
  @override
  State<ProductRow> createState() => _ProductRowState();
}

class _ProductRowState extends State<ProductRow> {
  int qty = 1;
  Timer? _added; // running while the button says Added

  @override
  void dispose() {
    _added?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product, left = shop.canAdd(p), q = qty.clamp(1, left < 1 ? 1 : left);
    return Panel(
      [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ProductPic(p, width: 88, height: 98),
                Positioned(right: 0, top: 0, child: Heart(p)),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, height: 1.2)),
                            small(p.size),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      strong(kwacha(p.price), size: 18.5),
                    ],
                  ),
                  const SizedBox(height: 9),
                  if (p.stock < 1)
                    const Btn('Out of stock', null, height: 44)
                  else if (left < 1)
                    Btn('All in your cart', () => open(context, const CartPage()), kind: Kind.light, height: 44)
                  else
                    Row(
                      children: [
                        QtyStepper(q, left, p.name, (v) => setState(() => qty = v)),
                        const SizedBox(width: 8),
                        Expanded(child: Btn(_added == null ? 'Add' : 'Added', () => _add(p, q), height: 44, kind: _added == null ? Kind.main : Kind.blue)),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
      padding: const EdgeInsets.all(12),
      onTap: () => open(context, ProductPage(p.id)),
    );
  }

  void _add(Product p, int q) {
    HapticFeedback.lightImpact();
    shop.addToCart(p, q);
    qty = 1;
    _added?.cancel();
    _added = Timer(const Duration(milliseconds: 1200), () => setState(() => _added = null));
    app.changed();
  }
}

/// A product's photo. It grows into place when its page opens.
class ProductPic extends StatelessWidget {
  const ProductPic(this.product, {super.key, this.width, required this.height, this.radius = 14, this.words = false});
  final Product product;
  final double? width;
  final double height, radius;
  final bool words;
  @override
  Widget build(BuildContext context) => Hero(
    tag: 'product-${product.id}',
    flightShuttleBuilder: (_, _, _, _, _) => Pic(product.picture, height: double.infinity, radius: 18),
    child: Pic(product.picture, width: width, height: height, radius: radius, words: words),
  );
}

class Heart extends StatelessWidget {
  const Heart(this.product, {super.key});
  final Product product;
  @override
  Widget build(BuildContext context) {
    final on = shop.favourites.contains(product.id);
    return Bump(
      on,
      child: IconButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          shop.toggleFavourite(product);
          app.changed();
        },
        isSelected: on,
        tooltip: on ? 'Remove ${product.name} from favourites' : 'Favourite ${product.name}',
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        padding: EdgeInsets.zero,
        icon: Container(
          padding: const EdgeInsets.all(5),
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Icon(on ? Icons.favorite : Icons.favorite_border, size: 19, color: on ? const Color(0xFFD3322B) : muted),
        ),
      ),
    );
  }
}

/// Stays at the bottom while shopping, with the total so far.
class CartBar extends StatelessWidget {
  const CartBar({super.key, this.safe = true});
  final bool safe; // leave room for the phone's own bottom bar
  @override
  Widget build(BuildContext context) => Live((_) {
    final n = shop.cartCount;
    return AnimatedSize(
      duration: motion(context, 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: n == 0
          ? const SizedBox(width: double.infinity)
          : ColoredBox(
              color: ground,
              child: SafeArea(
                top: false,
                bottom: safe,
                child: Middle(
                  heightFactor: 1,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: Semantics(
                      container: true,
                      button: true,
                      liveRegion: true,
                      child: Material(
                        color: blue,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => open(context, const CartPage()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Bump(
                                  n,
                                  child: Container(
                                    constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                    padding: const EdgeInsets.symmetric(horizontal: 7),
                                    decoration: BoxDecoration(color: orange, borderRadius: BorderRadius.circular(10)),
                                    child: Center(widthFactor: 1, heightFactor: 1, child: strong('$n')),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: strong('View cart', color: Colors.white)),
                                RollingMoney(shop.cartSubtotal, (t) => strong(t, size: 18, color: Colors.white)),
                                const SizedBox(width: 6),
                                const Icon(Icons.chevron_right, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  });
}

/// Fills the cart from an old order, then shows it.
void orderAgain(BuildContext context, Order o) {
  final (added, short) = shop.orderAgain(o);
  if (added == 0) return say(context, 'None of these can be added right now. Your cart may already hold all the stock.');
  HapticFeedback.lightImpact();
  app.changed();
  open(context, const CartPage());
  say(context, short.isEmpty ? 'Added to your cart at today\'s prices' : 'Added. Not enough stock for: ${short.join(', ')}');
}

class FavouritesPage extends StatelessWidget {
  const FavouritesPage({super.key});
  @override
  Widget build(BuildContext context) => Live((_) {
    final list = shop.favouriteProducts;
    return Screen('Favourites', bottom: const CartBar(), [
      if (list.isEmpty) const Empty('No favourites yet', text: 'Tap the heart on a product to keep it here.'),
      for (final p in list) ProductRow(p, key: ValueKey(p.id)),
    ]);
  });
}

class CategoriesTab extends StatelessWidget {
  const CategoriesTab({super.key});
  @override
  Widget build(BuildContext context) => Live(
    (_) => Screen(
      'Categories',
      actions: const [CartIcon()],
      [const CategoryGrid(), title('All products'), for (final p in shop.onSale) ProductRow(p, key: ValueKey(p.id))],
    ),
  );
}

class CategoryPage extends StatelessWidget {
  const CategoryPage(this.category, {super.key});
  final String category;
  @override
  Widget build(BuildContext context) => Live((_) {
    final list = shop.onSale.where((p) => p.category == category);
    return Screen(
      categories[category] ?? 'Products',
      actions: const [CartIcon()],
      bottom: const CartBar(),
      [if (list.isEmpty) const Empty('No products here yet'), for (final p in list) ProductRow(p, key: ValueKey(p.id))],
    );
  });
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String q = '';
  @override
  Widget build(BuildContext context) => Live((_) {
    final found = shop.search(q);
    return Screen(
      'Search',
      actions: const [CartIcon()],
      bottom: const CartBar(),
      [
        TextField(
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() => q = v),
          decoration: const InputDecoration(
            hintText: 'Search for groceries',
            prefixIcon: Icon(Icons.search, color: muted),
          ),
        ),
        if (found.isEmpty) const Empty('Nothing matches that search', text: 'Try a shorter word.'),
        for (final p in found) ProductRow(p, key: ValueKey(p.id)),
      ],
    );
  });
}

class ProductPage extends StatefulWidget {
  const ProductPage(this.id, {super.key});
  final int id;
  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  int qty = 1;
  @override
  Widget build(BuildContext context) => Live((_) {
    final p = shop.product(widget.id);
    if (p == null || !p.active) return const Screen('Product', [Empty('This product is not available')]);
    final left = shop.canAdd(p), q = qty.clamp(1, left < 1 ? 1 : left);
    return Screen(
      categories[p.category] ?? 'Product',
      actions: [Heart(p), const CartIcon()],
      bottom: const CartBar(),
      [
        ProductPic(p, height: 300, radius: 24, words: true, width: double.infinity),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title(p.name, size: 29),
                  const SizedBox(height: 4),
                  Text(p.size, style: const TextStyle(color: muted, fontSize: 17)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            title(kwacha(p.price), size: 30, weight: FontWeight.w800),
          ],
        ),
        Align(alignment: Alignment.centerLeft, child: Tag.stock(p)),
        if (p.about.isNotEmpty) Text(p.about, style: const TextStyle(fontSize: 16, height: 1.45)),
        if (p.stock > 0 && left < 1) ...[
          strong('All the stock is already in your cart.'),
          Btn('Go to cart', () => open(context, const CartPage())),
        ] else if (p.stock > 0) ...[
          Row(
            children: [
              Expanded(child: strong('Quantity')),
              QtyStepper(q, left, p.name, (v) => setState(() => qty = v)),
            ],
          ),
          Btn('Add to cart, ${kwacha(p.price * q)}', () {
            HapticFeedback.lightImpact();
            shop.addToCart(p, q);
            qty = 1;
            app.changed();
          }, height: 56),
        ],
      ],
    );
  });
}

// ---- cart and checkout ----
List<Widget> _totals() => [
  Pair('Subtotal', kwacha(shop.cartSubtotal)),
  Pair('Delivery fee', kwacha(shop.settings.deliveryFee)),
  const Divider(height: 1, color: line),
  Pair('Total', kwacha(shop.cartTotal), big: true),
];

class CartPage extends StatelessWidget {
  const CartPage({super.key});
  @override
  Widget build(BuildContext context) => Live((_) {
    final lines = shop.cartLines;
    return Screen('Your cart', [
      if (lines.isEmpty) Empty('Your cart is empty', actions: [Btn('Browse groceries', () => Navigator.of(context).pop())]),
      for (final (p, q) in lines)
        Panel([
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Pic(p.picture, width: 76, height: 98),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [strong(p.name), small('${p.size}, ${kwacha(p.price)} each')]),
                        ),
                        const SizedBox(width: 8),
                        strong(kwacha(p.price * q), size: 18.5),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        QtyStepper(q, p.stock, p.name, (v) {
                          shop.setCart(p, v);
                          app.changed();
                        }),
                        LinkBtn(
                          'Remove',
                          () {
                            final undo = shop.removeFromCart(p);
                            app.changed();
                            sayUndo(context, '${p.name} removed', () {
                              undo();
                              app.changed();
                            });
                          },
                          icon: Icons.delete_outline,
                          color: red,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ], padding: const EdgeInsets.all(12)),
      if (lines.isNotEmpty) Panel([..._totals(), Btn('Go to checkout', () => open(context, const CheckoutPage()))]),
    ]);
  });
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String method = shop.settings.methods.first, photo = '';
  bool keep = true;

  static const _notes = {'Airtel Money': 'Pay from your Airtel number', 'MTN Mobile Money': 'Pay from your MTN number', cash: 'Pay when your groceries arrive'};

  @override
  Widget build(BuildContext context) => Live((_) {
    final u = shop.user;
    if (u == null) return const Screen('Almost there', [NeedAccount('Create an account to place your order')]);
    if (shop.cartLines.isEmpty) return const Screen('Checkout', [Empty('Your cart is empty')]);
    final a = u.defaultAddress;
    return FormBox(
      {'name': u.name, 'phone': u.phone, 'address': a?.address ?? '', 'dir': a?.directions ?? ''},
      (context, f) => Screen('Checkout', [
        Panel([
          title('Delivery'),
          if (u.addresses.length > 1)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final x in u.addresses)
                  ActionChip(
                    label: Text(x.label),
                    onPressed: () {
                      f['address'] = x.address;
                      f['dir'] = x.directions;
                    },
                  ),
              ],
            ),
          f.field('name', 'Full name', must: true, type: TextInputType.name),
          f.field('phone', 'Phone number', must: true, type: TextInputType.phone, help: 'We call this number about your delivery.'),
          f.field('address', 'Delivery address', must: true, hint: 'House number, street, area'),
          f.field('dir', 'Extra directions', hint: 'Blue gate, opposite the church', lines: 2),
          if (photo.isNotEmpty) Pic(photo, height: 150, width: double.infinity),
          Btn(
            photo.isEmpty ? 'Add a photo of your gate' : 'Change photo',
            () async {
              final p = await choosePhoto(context);
              if (p != null && mounted) setState(() => photo = p);
            },
            kind: Kind.light,
            icon: Icons.photo_camera_outlined,
          ),
          if (a == null) Tick('Save this address for next time', keep, (v) => setState(() => keep = v)),
        ]),
        Panel([
          title('Payment'),
          for (final m in shop.settings.methods)
            Semantics(
              inMutuallyExclusiveGroup: true,
              checked: m == method,
              child: Material(
                color: m == method ? sky : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: BorderSide(color: m == method ? blue : line, width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => setState(() => method = m),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        Icon(m == method ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: m == method ? blue : muted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [strong(m), small(_notes[m] ?? '')]),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          small('Trial only: no payment is taken. The shop marks Mobile Money as paid by hand.'),
        ]),
        Panel([
          title('Your order'),
          for (final (p, q) in shop.cartLines) Pair('$q x ${p.name}', kwacha(p.price * q)),
          const Divider(height: 1, color: line),
          ..._totals(),
          f.problem,
          Btn('Place order, ${kwacha(shop.cartTotal)}', () {
            final (o, e) = shop.placeOrder(
              name: f['name'],
              phone: f['phone'],
              address: f['address'],
              directions: f['dir'],
              photo: photo,
              method: method,
              keepAddress: a == null && keep,
            );
            if (!f.ok(e)) return;
            HapticFeedback.mediumImpact();
            final nav = Navigator.of(context)..popUntil((r) => r.isFirst);
            app.changed();
            nav.push(MaterialPageRoute(builder: (_) => OrderPlacedPage(o!.seq)));
          }, height: 56),
        ]),
      ]),
    );
  });
}

class Tick extends StatelessWidget {
  const Tick(this.label, this.on, this.onChange, {super.key});
  final String label;
  final bool on;
  final ValueChanged<bool> onChange;
  @override
  Widget build(BuildContext context) => CheckboxListTile(
    value: on,
    onChanged: (v) => onChange(v ?? false),
    title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
    activeColor: blue,
  );
}

class OrderPlacedPage extends StatelessWidget {
  const OrderPlacedPage(this.seq, {super.key});
  final int seq;
  @override
  Widget build(BuildContext context) => Live((_) {
    final o = shop.order(seq);
    if (o == null) return const Screen('Order', [Empty('Order not found')]);
    return Screen('', [
      Panel(
        [
          const Center(child: PopIn(ms: 750, child: Rosette(116, tick: true))),
          title('Order placed', size: 32, color: Colors.white, weight: FontWeight.w800, align: TextAlign.center),
          Text(
            'Thank you, ${o.name.split(' ').first}. The shop has your order.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: pale, fontSize: 16.5),
          ),
        ],
        color: blue,
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      ),
      Panel([
        small('Order number'),
        title(o.number, size: 30, weight: FontWeight.w800),
        const Divider(height: 1, color: line),
        Pair('Total', kwacha(o.total)),
        Pair('Payment method', o.method),
        Pair('Payment status', '', child: PayTag(o.payment)),
        Pair('Deliver to', o.address),
      ]),
      Btn('Track order', () => open(context, TrackPage(seq)), kind: Kind.blue),
      Btn('Keep shopping', () => Navigator.of(context).pop(), kind: Kind.light),
      Tip(
        'Now try the other side: confirm this order as the shop owner.',
        action: 'Open as shop owner',
        onTap: () {
          switchSide(context, owner: true);
          open(context, AdminOrderPage(seq));
        },
      ),
    ]);
  });
}

// ---- orders ----
class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key});
  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  String show = 'All';
  @override
  Widget build(BuildContext context) => Live((_) {
    if (shop.user == null) return const Screen('My orders', [NeedAccount('Log in to see your orders')]);
    final list = shop.myOrders.where(
      (o) => switch (show) {
        'Delivered' => o.status == delivered,
        'Processing' => o.status != delivered && o.status != cancelled,
        _ => true,
      },
    );
    return Screen('My orders', [
      Pills(const ['All', 'Processing', 'Delivered'], show, (v) => setState(() => show = v)),
      if (list.isEmpty) Empty(show == 'All' ? 'No orders yet' : 'No orders here'),
      for (final o in list)
        Panel([
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [strong(o.number, size: 18), small('${when(o.placedAt)}, ${o.itemCount} ${o.itemCount == 1 ? 'item' : 'items'}')],
                ),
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
          Btn('Order again', () => orderAgain(context, o), kind: Kind.light, height: 46),
        ], onTap: () => open(context, TrackPage(o.seq))),
    ]);
  });
}

class TrackPage extends StatelessWidget {
  const TrackPage(this.seq, {super.key});
  final int seq;
  static const _says = [
    'The shop has your order',
    'The shop accepted your order',
    'Your groceries are being packed',
    'Your order is on its way',
    'Enjoy your groceries',
  ];

  @override
  Widget build(BuildContext context) => Live((_) {
    final o = shop.order(seq);
    if (o == null) return const Screen('Track order', [Empty('Order not found')]);
    final at = orderFlow.indexOf(o.status), off = o.status == cancelled, done = o.status == delivered;
    return Screen('Track order', [
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: ink,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      off
                          ? 'This order was'
                          : done
                          ? 'Delivered at'
                          : 'Estimated delivery',
                      style: const TextStyle(color: pale, fontSize: 16),
                    ),
                    const SizedBox(height: 3),
                    title(
                      off
                          ? 'Cancelled'
                          : done
                          ? clock(o.timeOf(delivered) ?? o.placedAt)
                          : '${clock(o.placedAt.add(const Duration(minutes: 60)))} to ${clock(o.placedAt.add(const Duration(minutes: 90)))}',
                      size: 34,
                      color: Colors.white,
                      weight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28, child: Cloth(tile: 28)),
            ],
          ),
        ),
      ),
      if (off)
        Panel([Text('Questions about this order? Contact the shop${shop.settings.phone.isEmpty ? '' : ' on ${shop.settings.phone}'}.')])
      else
        Panel([
          for (final (i, s) in orderFlow.indexed)
            _Step(i, s, i <= at ? _says[i] : '', i <= at ? o.timeOf(s) : null, done: i <= at, now: i == at && !done, last: i == 4),
        ], gap: 0),
      Panel([
        Pair('Order', o.number),
        for (final i in o.items) Pair('${i.qty} x ${i.name}', kwacha(i.amount)),
        Pair('Delivery fee', kwacha(o.deliveryFee)),
        Pair('Payment', '', child: PayTag(o.payment)),
        Pair('Deliver to', o.address),
        const Divider(height: 1, color: line),
        Pair('Total', kwacha(o.total), big: true),
      ]),
      Btn('Order again', () => orderAgain(context, o), kind: Kind.light, icon: Icons.replay),
    ]);
  });
}

class _Step extends StatelessWidget {
  const _Step(this.index, this.name, this.text, this.at, {required this.done, required this.now, required this.last});
  final int index;
  final String name, text;
  final DateTime? at;
  final bool done, now, last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 40,
          child: Column(
            children: [
              if (now)
                const PopIn(child: Rosette(40))
              else
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? blue : null,
                    border: done ? null : Border.all(color: const Color(0xFFA9B4D6), width: 2.5),
                  ),
                  child: done ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                ),
              if (!last)
                Expanded(
                  child: TweenAnimationBuilder(
                    tween: Tween(begin: 0.0, end: done && !now ? 1.0 : 0.0),
                    duration: motion(context, 350 + index * 250),
                    curve: Interval(index * .18, 1, curve: Curves.easeInOut),
                    builder: (_, v, _) => CustomPaint(size: const Size(4, double.infinity), painter: _LinePainter(v)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: now ? 7 : 3, bottom: last ? 0 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(fontSize: now ? 19 : 16, fontWeight: done ? FontWeight.w700 : FontWeight.w600, color: done ? ink : muted),
                ),
                if (text.isNotEmpty) small(text),
              ],
            ),
          ),
        ),
        if (at != null)
          Padding(
            padding: EdgeInsets.only(top: now ? 10 : 4),
            child: small(clock(at!)),
          ),
      ],
    ),
  );
}

/// The line between two steps, filled from the top as the order moves on.
class _LinePainter extends CustomPainter {
  const _LinePainter(this.filled);
  final double filled;
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height - 8;
    if (h <= 0) return;
    void bar(double tall, Color c) => canvas.drawRRect(RRect.fromLTRBR(0, 4, 4, 4 + tall, const Radius.circular(2)), Paint()..color = c);
    bar(h, line);
    if (filled > 0) bar(h * filled, blue);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.filled != filled;
}

class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key});
  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  final DateTime? seen = shop.user?.seen;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      shop.user?.seen = DateTime.now();
      app.changed();
    });
  }

  @override
  Widget build(BuildContext context) => Live((_) {
    if (shop.user == null) return const Screen('Notifications', [NeedAccount('Log in to see your notifications')]);
    final list = shop.notices;
    return Screen('Notifications', [
      if (list.isEmpty) const Empty('Nothing yet', text: 'Updates about your orders appear here.'),
      for (final n in list)
        Panel([
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(n.title == 'Payment received' ? Icons.payments_outlined : Icons.inventory_2_outlined, color: blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [strong(n.title), small(n.text), const SizedBox(height: 4), small(when(n.at))],
                ),
              ),
              if (seen == null || n.at.isAfter(seen!)) const Tag('New'),
            ],
          ),
        ], onTap: () => open(context, TrackPage(n.order.seq))),
    ]);
  });
}

// ---- profile ----
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) => Live((_) {
    final u = shop.user, s = shop.settings;
    final contact = [s.phone, s.email].where((x) => x.isNotEmpty).join(', ');
    return Screen('Profile', [
      if (u == null)
        const NeedAccount('Log in to see your profile')
      else ...[
        Panel(
          [
            Row(
              children: [
                Avatar(u.name, u.photo, size: 76),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title(u.name, size: 25, color: Colors.white),
                      const SizedBox(height: 3),
                      Text(u.phone, style: const TextStyle(color: pale, fontSize: 16)),
                    ],
                  ),
                ),
              ],
            ),
          ],
          color: blue,
          padding: const EdgeInsets.all(20),
        ),
        Panel(
          [
            _Line(Icons.place_outlined, 'Saved addresses', '${u.addresses.length} saved', () => open(context, const AddressesPage())),
            _Line(Icons.favorite_border, 'Favourites', '${shop.favouriteProducts.length} saved', () => open(context, const FavouritesPage())),
            _Line(Icons.notifications_none, 'Notifications', 'Order updates', () => open(context, const NoticesPage())),
            _Line(Icons.person_outline, 'Edit my details', 'Name, phone, email, photo', () => open(context, const DetailsPage())),
          ],
          padding: const EdgeInsets.symmetric(vertical: 4),
          gap: 0,
        ),
      ],
      if (contact.isNotEmpty) Panel([Text('Contact the shop: $contact')]),
      Btn('Open as shop owner', () => switchSide(context, owner: true), icon: Icons.storefront, kind: Kind.blue),
      if (u != null)
        Btn(
          'Log out',
          () {
            shop
              ..userId = null
              ..guest = false;
            app.changed();
          },
          icon: Icons.logout,
          kind: Kind.light,
        ),
    ]);
  });
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.name, this.text, this.onTap);
  final IconData icon;
  final String name, text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    leading: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: blue),
    ),
    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
    subtitle: small(text),
    trailing: const Icon(Icons.chevron_right, color: muted),
  );
}

class DetailsPage extends StatefulWidget {
  const DetailsPage({super.key});
  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  final u = shop.user!;
  late String photo = u.photo;
  @override
  Widget build(BuildContext context) => FormBox(
    {'name': u.name, 'phone': u.phone, 'email': u.email},
    (context, f) => Screen('My details', [
      Row(
        children: [
          Avatar(u.name, photo, size: 76),
          const SizedBox(width: 16),
          Flexible(
            child: Btn(
              'Change photo',
              () async {
                final p = await choosePhoto(context);
                if (p != null && mounted) setState(() => photo = p);
              },
              kind: Kind.light,
              wide: false,
            ),
          ),
        ],
      ),
      f.field('name', 'Full name', must: true, type: TextInputType.name),
      f.field('phone', 'Phone number', must: true, type: TextInputType.phone),
      f.field('email', 'Email', type: TextInputType.emailAddress),
      Btn('Save details', () {
        if (f.ok(shop.saveDetails(f['name'], f['phone'], f['email'], photo))) _entered(context);
      }),
    ]),
  );
}

class AddressesPage extends StatelessWidget {
  const AddressesPage({super.key});
  @override
  Widget build(BuildContext context) => Live((_) {
    final list = shop.user?.addresses ?? [];
    return Screen('Saved addresses', [
      if (list.isEmpty) const Empty('No saved addresses'),
      for (final (i, a) in list.indexed)
        Panel([
          Row(
            children: [
              Expanded(child: title(a.label)),
              if (a.isDefault) const Tag('Default'),
            ],
          ),
          Text(a.address, style: const TextStyle(fontSize: 16)),
          if (a.directions.isNotEmpty) small(a.directions),
          Wrap(
            children: [
              LinkBtn('Edit', () => open(context, AddressPage(i))),
              if (!a.isDefault)
                LinkBtn('Make default', () {
                  shop.makeDefault(a);
                  app.changed();
                }),
              LinkBtn('Delete', () {
                shop.deleteAddress(a);
                app.changed();
              }, color: red),
            ],
          ),
        ], gap: 6),
      Btn('Add an address', () => open(context, const AddressPage(null)), icon: Icons.add),
    ]);
  });
}

class AddressPage extends StatelessWidget {
  const AddressPage(this.index, {super.key});
  final int? index;
  @override
  Widget build(BuildContext context) {
    final a = index == null ? null : shop.user!.addresses[index!];
    return FormBox(
      {'label': a?.label ?? '', 'address': a?.address ?? '', 'dir': a?.directions ?? ''},
      (context, f) => Screen(a == null ? 'Add an address' : 'Edit address', [
        f.field('label', 'Name for this address', must: true, hint: 'Home, Work, Mum'),
        f.field('address', 'Address', must: true, hint: 'House number, street, area'),
        f.field('dir', 'Extra directions', hint: 'Blue gate, opposite the church', lines: 2),
        Btn('Save address', () {
          if (f.ok(shop.saveAddress(index, f['label'], f['address'], f['dir']))) _entered(context);
        }),
      ]),
    );
  }
}
