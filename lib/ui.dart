// The look of the app: colours, text, buttons, and small shared pieces.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';

const ink = Color(0xFF0F1738), blue = Color(0xFF2340C7), orange = Color(0xFFFF8A1F), sky = Color(0xFFE4EAFF);
const ground = Color(0xFFF2F4FB), muted = Color(0xFF525D85), line = Color(0xFFD9DFF1), red = Color(0xFFA3211A);
const green = Color(0xFF14623B), amber = Color(0xFF7A4200), pale = Color(0xFFDCE4FF);

/// Holds the shop, saves every change on the phone, and refreshes the screens.
class AppState extends ChangeNotifier {
  Store store = Store();
  SharedPreferences? _prefs;
  static const _key = 'day-to-day-v1';

  Future<void> open() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      store = Store.decode(_prefs!.getString(_key));
    } catch (_) {
      // Storage is not available: the app still works until it is closed.
    }
    notifyListeners();
  }

  void changed() {
    _prefs?.setString(_key, store.encode());
    notifyListeners();
  }

  void startAgain() {
    store = Store()..ownerSide = true;
    changed();
  }
}

final app = AppState();
Store get shop => app.store;

/// Rebuilds whenever the shop changes.
class Live extends StatelessWidget {
  const Live(this.builder, {super.key});
  final Widget Function(BuildContext) builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (c, _) => builder(c));
}

ThemeData appTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: blue,
    primary: blue,
    onPrimary: Colors.white,
    secondary: orange,
    onSecondary: ink,
    surface: Colors.white,
    onSurface: ink,
    error: red,
  );
  OutlineInputBorder edge(Color c, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: BorderSide(color: c, width: w),
  );
  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Figtree',
    scaffoldBackgroundColor: ground,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: ground,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Bricolage', fontWeight: FontWeight.w700, fontSize: 24, color: ink, letterSpacing: -.4),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: sky,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(fontFamily: 'Figtree', fontSize: 13, fontWeight: FontWeight.w600, color: s.contains(WidgetState.selected) ? blue : muted),
      ),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? blue : muted)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: muted),
      helperStyle: const TextStyle(color: muted, fontSize: 14),
      helperMaxLines: 3,
      errorMaxLines: 3,
      errorStyle: const TextStyle(color: red, fontSize: 14, fontWeight: FontWeight.w600),
      enabledBorder: edge(const Color(0xFF8E9AC4), 1.5),
      focusedBorder: edge(blue, 2),
      errorBorder: edge(red, 1.5),
      focusedErrorBorder: edge(red, 2),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontFamily: 'Figtree', color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
    ),
  );
}

// ---- text ----
Text title(String t, {double size = 21, Color color = ink, FontWeight weight = FontWeight.w700, TextAlign? align}) => Text(
  t,
  textAlign: align,
  style: TextStyle(fontFamily: 'Bricolage', fontWeight: weight, fontSize: size, height: 1.12, color: color, letterSpacing: -size * .02),
);
Text small(String t, {Color color = muted, TextAlign? align}) => Text(
  t,
  textAlign: align,
  style: TextStyle(fontSize: 14.5, color: color, height: 1.35),
);
Text strong(String t, {double size = 16, Color color = ink}) => Text(
  t,
  style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color),
);

void say(BuildContext c, String message) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 3)));

Future<T?> open<T>(BuildContext c, Widget page) => Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

void sayUndo(BuildContext c, String message, VoidCallback undo) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      content: Text(message),
      persist: false,
      duration: const Duration(seconds: 6),
      action: SnackBarAction(label: 'Undo', textColor: orange, onPressed: undo),
    ),
  );

// ---- movement ----
/// How long a movement takes. None at all if the phone is set to reduce motion.
Duration motion(BuildContext c, int ms) => MediaQuery.disableAnimationsOf(c) ? Duration.zero : Duration(milliseconds: ms);

/// Gives its child a small bounce whenever [value] changes.
class Bump extends StatefulWidget {
  const Bump(this.value, {super.key, required this.child});
  final Object value;
  final Widget child;
  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
  late final _size = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3).chain(CurveTween(curve: Curves.easeOut)), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)), weight: 65),
  ]).animate(_c);
  @override
  void didUpdateWidget(Bump old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !MediaQuery.disableAnimationsOf(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _size, child: widget.child);
}

/// Grows into place once, with a slight turn.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.ms = 600});
  final Widget child;
  final int ms;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: motion(context, ms),
    curve: Curves.easeOutBack,
    child: child,
    builder: (_, v, w) => Transform.rotate(
      angle: (1 - v) * -.8,
      child: Transform.scale(scale: .4 + .6 * v, child: w),
    ),
  );
}

/// Money that counts up or down to its new value.
class RollingMoney extends StatelessWidget {
  const RollingMoney(this.value, this.builder, {super.key});
  final num value;
  final Widget Function(String) builder;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: value.toDouble(), end: value.toDouble()),
    duration: motion(context, 380),
    curve: Curves.easeOut,
    builder: (_, v, _) => builder(kwacha(v == value ? value : v.round())),
  );
}

// ---- buttons ----
enum Kind { main, blue, light, danger }

class Btn extends StatelessWidget {
  const Btn(this.label, this.onTap, {super.key, this.icon, this.kind = Kind.main, this.wide = true, this.height = 52});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Kind kind;
  final bool wide;
  final double height;
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      Kind.main => (orange, ink),
      Kind.blue => (blue, Colors.white),
      Kind.light => (Colors.white, blue),
      Kind.danger => (Colors.white, red),
    };
    final light = kind == Kind.light || kind == Kind.danger;
    return SizedBox(
      width: wide ? double.infinity : null,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: const Color(0xFFE3E6F0),
          disabledForegroundColor: muted,
          minimumSize: Size(0, height),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: light ? const BorderSide(color: Color(0xFFB9C6F5), width: 2) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontFamily: 'Figtree', fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 21), const SizedBox(width: 8)],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

class LinkBtn extends StatelessWidget {
  const LinkBtn(this.label, this.onTap, {super.key, this.icon, this.color = blue});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      textStyle: const TextStyle(fontFamily: 'Figtree', fontSize: 15.5, fontWeight: FontWeight.w700),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 5)],
        Flexible(child: Text(label)),
      ],
    ),
  );
}

/// Pill buttons where one is picked.
class Pills extends StatelessWidget {
  const Pills(this.options, this.picked, this.onPick, {super.key, this.label});
  final List<String> options;
  final String picked;
  final ValueChanged<String> onPick;
  final String Function(String)? label;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final o in options)
        Semantics(
          selected: o == picked,
          child: TextButton(
            onPressed: () => onPick(o),
            style: TextButton.styleFrom(
              backgroundColor: o == picked ? blue : Colors.white,
              foregroundColor: o == picked ? Colors.white : ink,
              minimumSize: const Size(44, 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              shape: StadiumBorder(side: BorderSide(color: o == picked ? blue : const Color(0xFFA9B4D6), width: 1.5)),
              textStyle: const TextStyle(fontFamily: 'Figtree', fontSize: 15, fontWeight: FontWeight.w600),
            ),
            child: Text(label?.call(o) ?? o),
          ),
        ),
    ],
  );
}

class QtyStepper extends StatelessWidget {
  const QtyStepper(this.qty, this.most, this.name, this.onChange, {super.key});
  final int qty, most;
  final String name;
  final ValueChanged<int> onChange;
  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, String tip, VoidCallback? f) => IconButton(
      onPressed: f,
      icon: Icon(i, size: 20),
      color: blue,
      disabledColor: const Color(0xFFA9B4D6),
      tooltip: '$tip $name',
      constraints: const BoxConstraints.tightFor(width: 42, height: 44),
      padding: EdgeInsets.zero,
    );
    return DecoratedBox(
      decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          b(Icons.remove, 'One less', qty > 1 ? () => onChange(qty - 1) : null),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          b(Icons.add, 'One more', qty < most ? () => onChange(qty + 1) : null),
        ],
      ),
    );
  }
}

// ---- boxes ----
class Panel extends StatelessWidget {
  const Panel(this.children, {super.key, this.onTap, this.color = Colors.white, this.gap = 12, this.padding = const EdgeInsets.all(16)});
  final List<Widget> children;
  final VoidCallback? onTap;
  final Color color;
  final double gap;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Semantics(
      container: true,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced(children, gap)),
        ),
      ),
    ),
  );
}

List<Widget> spaced(List<Widget> w, double gap) => [
  for (final (i, x) in w.indexed) ...[if (i > 0) SizedBox(height: gap), x],
];

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.bg = sky, this.fg = blue});
  factory Tag.status(String s) {
    final (b, f) = switch (s) {
      received => (const Color(0xFFFFE9CC), amber),
      outForDelivery => (blue, Colors.white),
      delivered => (const Color(0xFFDDF3E6), green),
      cancelled => (const Color(0xFFFDE3E1), red),
      _ => (sky, blue),
    };
    return Tag(s, bg: b, fg: f);
  }
  factory Tag.stock(Product p) => p.stock < 1
      ? const Tag('Out of stock', bg: Color(0xFFFDE3E1), fg: red)
      : p.isLow
      ? Tag('Only ${p.stock} left', bg: const Color(0xFFFFE9CC), fg: amber)
      : const Tag('In stock', bg: Color(0xFFDDF3E6), fg: green);
  final String text;
  final Color bg, fg;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
    child: Text(
      text,
      style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600),
    ),
  );
}

/// Payment status looks different from order status on purpose.
class PayTag extends StatelessWidget {
  const PayTag(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final c = switch (status) {
      paid => green,
      pending => amber,
      failed => red,
      _ => const Color(0xFF38426A),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            status,
            style: TextStyle(color: c, fontSize: 14.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class Pair extends StatelessWidget {
  const Pair(this.name, this.value, {super.key, this.big = false, this.child});
  final String name, value;
  final bool big;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    TextStyle style(Color c, FontWeight w) => TextStyle(color: c, fontSize: big ? 20 : 16, fontWeight: big ? FontWeight.w700 : w);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(name, style: style(big ? ink : muted, FontWeight.w400))),
        const SizedBox(width: 14),
        Expanded(
          child: Align(
            alignment: Alignment.topRight,
            child: child ?? Text(value, textAlign: TextAlign.right, style: style(ink, FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

class Tip extends StatelessWidget {
  const Tip(this.text, {super.key, this.action, this.onTap, this.bg = const Color(0xFFFFE9CC), this.fg = const Color(0xFF5E3200)});
  final String text;
  final String? action;
  final VoidCallback? onTap;
  final Color bg, fg;
  @override
  Widget build(BuildContext context) => Panel([
    Text(text, style: TextStyle(color: fg, fontSize: 16, height: 1.35)),
    if (action != null)
      Align(
        alignment: Alignment.centerLeft,
        child: Btn(action!, onTap, wide: false, height: 46, kind: bg == sky ? Kind.blue : Kind.main),
      ),
  ], color: bg);
}

class Empty extends StatelessWidget {
  const Empty(this.head, {super.key, this.text, this.actions = const []});
  final String head;
  final String? text;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 8),
    child: Column(
      children: spaced([const Rosette(88), title(head, align: TextAlign.center), if (text != null) small(text!, align: TextAlign.center), ...actions], 14),
    ),
  );
}

/// A normal screen: title bar, then content that scrolls.
class Screen extends StatelessWidget {
  const Screen(this.name, this.children, {super.key, this.actions = const [], this.drawer, this.bottom, this.gap = 14});
  final String name;
  final List<Widget> children, actions;
  final Widget? drawer, bottom;
  final double gap;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(name), actions: [...actions, const SizedBox(width: 8)]),
    drawer: drawer,
    bottomNavigationBar: bottom,
    body: Middle(ListView(padding: EdgeInsets.fromLTRB(16, 6, 16, 28 + MediaQuery.paddingOf(context).bottom), children: spaced(children, gap))),
  );
}

/// Keeps content a comfortable width on tablets.
class Middle extends StatelessWidget {
  const Middle(this.child, {super.key, this.heightFactor});
  final Widget child;
  final double? heightFactor;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: heightFactor,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child),
  );
}

// ---- pictures ----
final _decoded = <String, Uint8List>{};
Uint8List _bytes(String b64) => _decoded.putIfAbsent(b64, () => base64Decode(b64));

class Pic extends StatelessWidget {
  const Pic(this.picture, {super.key, this.width, required this.height, this.radius = 14, this.words = false});
  final String picture;
  final double? width;
  final double height, radius;
  final bool words;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Container(
      width: width,
      height: height,
      color: sky,
      alignment: Alignment.center,
      child: picture.isEmpty
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.photo_camera_outlined, color: muted, size: words ? 34 : 24),
                if (words) ...[const SizedBox(height: 6), small('No picture yet')],
              ],
            )
          : Image.memory(_bytes(picture), width: double.infinity, height: height, fit: BoxFit.cover, gaplessPlayback: true),
    ),
  );
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, this.photo, {super.key, this.size = 44});
  final String name, photo;
  final double size;
  @override
  Widget build(BuildContext context) => photo.isNotEmpty
      ? Pic(photo, width: size, height: size, radius: size * .31)
      : Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(size * .31)),
          child: Text(
            name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w.characters.first.toUpperCase()).join(),
            style: TextStyle(color: blue, fontWeight: FontWeight.w700, fontSize: size * .36),
          ),
        );
}

/// Asks for camera or gallery, and returns a small photo as text.
Future<String?> choosePhoto(BuildContext context) async {
  final from = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: blue),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: blue),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (from == null) return null;
  try {
    final f = await ImagePicker().pickImage(source: from, maxWidth: 600, maxHeight: 600, imageQuality: 78);
    return f == null ? null : base64Encode(await f.readAsBytes());
  } catch (_) {
    if (context.mounted) say(context, 'Could not open that photo. Check that the app may use your photos.');
    return null;
  }
}

// ---- forms ----
/// Remembers what is typed in a form and shows errors under the right field.
class FormBox extends StatefulWidget {
  const FormBox(this.start, this.builder, {super.key});
  final Map<String, String> start;
  final Widget Function(BuildContext, FormBoxState) builder;
  @override
  State<FormBox> createState() => FormBoxState();
}

class FormBoxState extends State<FormBox> {
  final _text = <String, TextEditingController>{};
  FieldError? error;

  TextEditingController _of(String k) => _text.putIfAbsent(k, () => TextEditingController(text: widget.start[k] ?? ''));
  String operator [](String k) => _of(k).text;
  void operator []=(String k, String v) => _of(k).text = v;

  /// Shows the error if there is one. True means all is well.
  bool ok(FieldError? e) {
    setState(() => error = e);
    if (e == null) FocusScope.of(context).unfocus();
    return e == null;
  }

  void refresh(VoidCallback f) => setState(f);

  Widget field(String k, String label, {String? hint, String? help, TextInputType? type, int lines = 1, bool must = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: label),
            if (must)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: red),
              ),
          ],
        ),
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5),
      ),
      const SizedBox(height: 7),
      TextField(
        controller: _of(k),
        keyboardType: type,
        minLines: lines,
        maxLines: lines,
        textCapitalization: type == null ? TextCapitalization.sentences : TextCapitalization.none,
        decoration: InputDecoration(hintText: hint, helperText: help, errorText: error?.field == k ? error!.message : null),
      ),
    ],
  );

  /// A message that belongs to the whole form.
  Widget get problem => error == null
      ? const SizedBox.shrink()
      : Semantics(
          liveRegion: true,
          child: Text(
            error!.message,
            style: const TextStyle(color: red, fontWeight: FontWeight.w600, fontSize: 15.5),
          ),
        );

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, this);
}

// ---- the printed-cloth pattern ----
void paintRosette(Canvas c, Offset at, double r, {Color disc = ink, bool tick = false}) {
  final p = Paint()..isAntiAlias = true;
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(r / 58);
  c.drawCircle(Offset.zero, 58, p..color = disc);
  for (var i = 0; i < 8; i++) {
    c.save();
    c.rotate(i * pi / 4);
    c.drawOval(Rect.fromCenter(center: const Offset(0, -29), width: 17, height: 34), p..color = i.isEven ? Colors.white : const Color(0xFF7F9BFF));
    c.restore();
  }
  c.drawCircle(Offset.zero, tick ? 25 : 14, p..color = orange);
  if (tick) {
    c.drawPath(
      Path()
        ..moveTo(-11, 1)
        ..lineTo(-3, 9)
        ..lineTo(12, -8),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
  c.restore();
}

class Rosette extends StatelessWidget {
  const Rosette(this.size, {super.key, this.disc = ink, this.tick = false});
  final double size;
  final Color disc;
  final bool tick;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _RosettePainter(disc, tick));
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter(this.disc, this.tick);
  final Color disc;
  final bool tick;
  @override
  void paint(Canvas canvas, Size size) => paintRosette(canvas, size.center(Offset.zero), size.width / 2, disc: disc, tick: tick);
  @override
  bool shouldRepaint(_RosettePainter old) => old.disc != disc || old.tick != tick;
}

class Cloth extends StatelessWidget {
  const Cloth({super.key, this.tile = 110});
  final double tile;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: CustomPaint(size: Size.infinite, painter: _ClothPainter(tile)),
    ),
  );
}

class _ClothPainter extends CustomPainter {
  const _ClothPainter(this.tile);
  final double tile;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = orange);
    final d = tile * .2, corner = Paint()..color = blue;
    for (var x = 0.0; x <= size.width + tile; x += tile) {
      for (var y = 0.0; y <= size.height + tile; y += tile) {
        canvas.drawPath(Path()..addPolygon([Offset(x, y - d), Offset(x + d, y), Offset(x, y + d), Offset(x - d, y)], true), corner);
        paintRosette(canvas, Offset(x + tile / 2, y + tile / 2), tile * .44);
      }
    }
  }

  @override
  bool shouldRepaint(_ClothPainter old) => old.tile != tile;
}
