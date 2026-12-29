import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';

import '../domain/company.dart';
import 'platform_providers.dart';
import 'super_admin_router.dart';
import 'widgets/admins_card.dart';
import 'widgets/company_labels.dart';
import 'widgets/platform_actions.dart';

class CompanyScreen extends ConsumerWidget {
  const CompanyScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(platformProvider),
        onRetry: () => ref.invalidate(platformProvider),
        builder: (platform) => switch (platform.company(id)) {
          null => const BoraqCard(
            child: Column(
              children: [
                BoraqEmptyState(
                  icon: Icons.apartment_outlined,
                  title: 'لم يُعثر على هذه الشركة',
                  message: 'قد يكون العنوان غير صحيح.',
                ),
                _BackButton(),
              ],
            ),
          ),
          final company => _content(context, ref, platform, company),
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    Platform platform,
    Company company,
  ) {
    final actions = PlatformActions(context, ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqCard(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: BoraqSpacing.md,
            runSpacing: BoraqSpacing.md,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: BoraqSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    company.name,
                    style: BoraqText.headlineLg.on(BoraqColors.onSurface),
                  ),
                  CompanyStatusBadge(company.status),
                ],
              ),
              Wrap(
                spacing: BoraqSpacing.sm,
                runSpacing: BoraqSpacing.sm,
                children: [
                  const _BackButton(),
                  OutlinedButton.icon(
                    key: const ValueKey('edit-company'),
                    onPressed: () => actions.editCompany(company),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('تعديل'),
                  ),
                  if (company.status != CompanyStatus.active)
                    FilledButton(
                      key: const ValueKey('activate-company'),
                      onPressed: () => actions.activateCompany(company),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text('تفعيل الشركة'),
                    ),
                  if (company.status != CompanyStatus.inactive)
                    OutlinedButton.icon(
                      key: const ValueKey('deactivate-company'),
                      onPressed: () => actions.deactivateCompany(company),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: BoraqColors.error,
                      ),
                      icon: const Icon(Icons.block_outlined, size: 16),
                      label: Text(
                        company.status == CompanyStatus.stopping
                            ? 'إكمال الإيقاف'
                            : 'إيقاف',
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (company.status == CompanyStatus.stopping) _StoppingNote(company),
        BoraqCardGrid(
          columnsFor: (width) => width >= 720 ? 2 : 1,
          children: [
            _FactsCard(
              title: 'البيانات الأساسية',
              facts: [
                ('المدينة', company.city ?? 'غير مسجلة'),
                (
                  'رقم الهاتف',
                  switch (company.phone) {
                    null => 'غير مسجل',
                    final phone => BoraqFormat.ltr(phone),
                  },
                ),
                ('تاريخ التسجيل', BoraqFormat.date(company.createdAt)),
                ('رحلات اليوم', BoraqFormat.number(company.tripsToday)),
                (
                  'حجوزات هذا الشهر',
                  BoraqFormat.number(company.bookingsThisMonth),
                ),
              ],
            ),
            _FactsCard(
              title: 'الفريق والحافلات',
              facts: [
                ('الموظفون', BoraqFormat.number(company.employees)),
                ('مساعدو السائقين', BoraqFormat.number(company.assistants)),
                ('السائقون', BoraqFormat.number(company.drivers)),
                ('الحافلات', BoraqFormat.number(company.buses)),
                ('رحلات جارية الآن', BoraqFormat.number(company.ongoingTrips)),
              ],
            ),
          ],
        ),
        AdminsCard(
          title: 'مدراء الشركة',
          platform: platform,
          admins: platform.adminsOf(company.id),
          showsCompany: false,
          filters: [
            OutlinedButton.icon(
              key: const ValueKey('add-admin'),
              onPressed: () => actions.addAdmin([company]),
              icon: const Icon(Icons.person_add_alt_outlined, size: 16),
              label: const Text('إضافة مدير'),
            ),
          ],
          empty: const BoraqEmptyState(
            icon: Icons.group_outlined,
            title: 'لا يوجد مدير لهذه الشركة',
            message: 'أضف مديراً ليبدأ العمل على لوحة الشركة.',
          ),
        ),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) => OutlinedButton(
    key: const ValueKey('back-to-companies'),
    onPressed: () => context.go(PlatformDestination.companies.path),
    child: const Text('العودة إلى الشركات'),
  );
}

/// What the company still has to finish before it can be deactivated.
class _StoppingNote extends StatelessWidget {
  const _StoppingNote(this.company);

  final Company company;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      decoration: const BoxDecoration(
        color: BoraqColors.warningContainer,
        borderRadius: BoraqRadius.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BoraqSpacing.sm,
        children: [
          const Icon(
            Icons.hourglass_bottom_outlined,
            size: 20,
            color: BoraqColors.warning,
          ),
          Expanded(
            child: Text(
              company.hasOpenTrips
                  ? 'لا تستقبل الشركة حجوزات جديدة. بقي قبل إكمال الإيقاف: '
                        '${describeOpenTrips(company)}، وعدد الحجوزات المفتوحة '
                        '${BoraqFormat.number(company.openBookings)}.'
                  : 'انتهت رحلات الشركة المحجوزة، ويمكنك الآن إكمال الإيقاف.',
              style: BoraqText.bodyMd.on(BoraqColors.onWarningContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.title, required this.facts});

  final String title;
  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          BoraqSectionTitle(title: title),
          for (final (label, value) in facts) ...[
            const Divider(),
            Row(
              spacing: BoraqSpacing.md,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: BoraqText.labelLg.on(BoraqColors.onSurface),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
