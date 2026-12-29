import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/reload_after_change.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';

import '../data/staff_repository_provider.dart';
import '../domain/entities/staff_member.dart';

/// The role shown in the table, or null for both.
final staffRoleFilterProvider =
    NotifierProvider.autoDispose<StaffRoleFilter, StaffRole?>(
      StaffRoleFilter.new,
    );

class StaffRoleFilter extends Notifier<StaffRole?> {
  @override
  StaffRole? build() => null;

  void show(StaffRole? role) => state = role;
}

final staffProvider =
    AsyncNotifierProvider.autoDispose<StaffController, StaffOverview>(
      StaffController.new,
    );

class StaffController extends AsyncNotifier<StaffOverview>
    with ReloadAfterChange {
  @override
  Future<StaffOverview> build() =>
      ref.watch(staffRepositoryProvider).loadStaff();

  Future<void> create(NewStaff staff) async {
    await ref.read(staffRepositoryProvider).createStaff(staff);
    if (!ref.mounted) return;
    // The new account must not be hidden by an earlier filter.
    ref.read(staffRoleFilterProvider.notifier).show(null);
    await reload();
  }

  Future<void> save(StaffMember member, StaffDetails details) => change(
    () => ref.read(staffRepositoryProvider).updateStaff(member.id, details),
  );
}

/// The accounts left by the filter and the search.
final visibleStaffProvider = Provider.autoDispose<List<StaffMember>>((ref) {
  final members =
      ref.watch(staffProvider).value?.members ?? const <StaffMember>[];
  final role = ref.watch(staffRoleFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.employees));
  return [
    for (final member in members)
      if ((role == null || member.role == role) && member.matches(query))
        member,
  ];
});
