import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'admin.dart';
import 'customer.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.open();
  runApp(const DayToDayApp());
}

class DayToDayApp extends StatelessWidget {
  const DayToDayApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Day to Day Assistant',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Live(
        (_) => shop.ownerSide
            ? const AdminHome()
            : shop.user == null && !shop.guest
            ? const WelcomePage()
            : const CustomerHome(),
      ),
    ),
  );
}

/// Switches between the customer side and the shop owner side.
void switchSide(BuildContext context, {required bool owner}) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  shop.ownerSide = owner;
  app.changed();
}
