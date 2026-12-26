import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'assistant_router.dart';

/// The bottom navigation under the three main screens.
class AssistantShell extends StatelessWidget {
  const AssistantShell({super.key, required this.path, required this.child});

  final String path;
  final Widget child;

  static const _paths = [
    AssistantPaths.home,
    AssistantPaths.currentTrip,
    AssistantPaths.profile,
  ];

  @override
  Widget build(BuildContext context) {
    final index = _paths.indexOf(path);
    return PopScope(
      // Back leads to the home screen first, then out of the app.
      canPop: index <= 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AssistantPaths.home);
      },
      child: Scaffold(
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index < 0 ? 0 : index,
          onDestinationSelected: (index) => context.go(_paths[index]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              label: 'الرحلة الحالية',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'الملف الشخصي',
            ),
          ],
        ),
      ),
    );
  }
}
