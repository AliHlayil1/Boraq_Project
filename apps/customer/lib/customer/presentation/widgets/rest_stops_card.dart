import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

class RestStopsCard extends StatelessWidget {
  const RestStopsCard({super.key, required this.stops});

  final List<RestStop> stops;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          BoraqSectionTitle(
            title: 'الاستراحات على الطريق',
            subtitle: stops.isEmpty
                ? 'لا توجد استراحات في هذه الرحلة.'
                : 'للاستراحة فقط، ولا صعود أو نزول نهائي فيها.',
          ),
          for (final stop in stops)
            Row(
              spacing: BoraqSpacing.sm,
              children: [
                const Icon(
                  Icons.local_cafe_outlined,
                  size: 20,
                  color: BoraqColors.accent,
                ),
                Expanded(
                  child: Text(
                    stop.name,
                    style: BoraqText.bodyMd.on(BoraqColors.onSurface),
                  ),
                ),
                Text(
                  '${stop.duration.inMinutes} دقيقة',
                  style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
