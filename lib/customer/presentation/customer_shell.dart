import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'customer_router.dart';

/// The bottom navigation under the four main screens.
class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key, required this.path, required this.child});

  final String path;
  final Widget child;

  static const _tabs = [
    (CustomerPaths.home, Icons.home_outlined, 'الرئيسية'),
    (CustomerPaths.bookings, Icons.confirmation_number_outlined, 'حجوزاتي'),
    (CustomerPaths.tickets, Icons.qr_code_2, 'تذاكري'),
    (CustomerPaths.account, Icons.person_outline, 'حسابي'),
  ];

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexWhere((tab) => tab.$1 == path);
    return PopScope(
      // Back leads to the home screen first, then out of the app.
      canPop: index <= 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(CustomerPaths.home);
      },
      child: Scaffold(
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index < 0 ? 0 : index,
          onDestinationSelected: (index) => context.go(_tabs[index].$1),
          destinations: [
            for (final (_, icon, label) in _tabs)
              NavigationDestination(icon: Icon(icon), label: label),
          ],
        ),
      ),
    );
  }
}
