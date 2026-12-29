import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Full-page loading or failure state.
class BoraqPageMessage extends StatelessWidget {
  const BoraqPageMessage.loading({super.key}) : onRetry = null;

  const BoraqPageMessage.failure({
    super.key,
    required VoidCallback this.onRetry,
  });

  /// Null while loading.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final onRetry = this.onRetry;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 120),
      child: Column(
        spacing: BoraqSpacing.md,
        children: [
          if (onRetry == null)
            const CircularProgressIndicator()
          else
            const Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: BoraqColors.onSurfaceVariant,
            ),
          Text(
            onRetry == null
                ? 'جاري تحميل البيانات...'
                : 'تعذّر تحميل البيانات، يرجى المحاولة مجدداً',
            textAlign: TextAlign.center,
            style: BoraqText.titleMd.on(BoraqColors.onSurface),
          ),
          if (onRetry != null)
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('إعادة المحاولة'),
            ),
        ],
      ),
    );
  }
}
