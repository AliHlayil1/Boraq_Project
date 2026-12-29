import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/reload_after_change.dart';

import '../data/platform_repository_provider.dart';
import '../domain/company.dart';
import '../domain/platform_repository.dart';

/// The companies and their admins, for every screen.
final platformProvider =
    AsyncNotifierProvider.autoDispose<PlatformController, Platform>(
      PlatformController.new,
    );

class PlatformController extends AsyncNotifier<Platform>
    with ReloadAfterChange {
  PlatformRepository get _repository => ref.read(platformRepositoryProvider);

  @override
  Future<Platform> build() =>
      ref.watch(platformRepositoryProvider).loadPlatform();

  Future<void> addCompany(CompanyDetails details, NewCompanyAdmin admin) =>
      change(() => _repository.addCompany(details, admin));

  Future<void> updateCompany(String companyId, CompanyDetails details) =>
      change(() => _repository.updateCompany(companyId, details));

  /// Whether the company is now deactivated, rather than finishing its trips.
  Future<bool> deactivateCompany(String companyId) async {
    final isDone = await _repository.deactivateCompany(companyId);
    await reload();
    return isDone;
  }

  Future<void> activateCompany(String companyId) =>
      change(() => _repository.activateCompany(companyId));

  Future<void> addAdmin(String companyId, NewCompanyAdmin admin) =>
      change(() => _repository.addAdmin(companyId, admin));

  Future<void> setAdminActive(String adminId, {required bool isActive}) =>
      change(() => _repository.setAdminActive(adminId, isActive: isActive));
}

/// What a list shows: a search, and one status or all of them.
class ListFilter<S extends Enum> {
  const ListFilter({this.query = '', this.status});

  final String query;
  final S? status;
}

class ListFilterController<S extends Enum> extends Notifier<ListFilter<S>> {
  @override
  ListFilter<S> build() => ListFilter<S>();

  void search(String query) =>
      state = ListFilter(query: query, status: state.status);

  void show(S? status) =>
      state = ListFilter(query: state.query, status: status);
}

final companyFilterProvider =
    NotifierProvider.autoDispose<
      ListFilterController<CompanyStatus>,
      ListFilter<CompanyStatus>
    >(ListFilterController.new);

final visibleCompaniesProvider = Provider.autoDispose<List<Company>>((ref) {
  final companies = ref.watch(platformProvider).value?.companies ?? const [];
  final filter = ref.watch(companyFilterProvider);
  return [
    for (final company in companies)
      if ((filter.status == null || company.status == filter.status) &&
          company.matches(filter.query))
        company,
  ];
});

enum AccountStatus { active, inactive }

final adminFilterProvider =
    NotifierProvider.autoDispose<
      ListFilterController<AccountStatus>,
      ListFilter<AccountStatus>
    >(ListFilterController.new);

final visibleAdminsProvider = Provider.autoDispose<List<CompanyAdmin>>((ref) {
  final admins = ref.watch(platformProvider).value?.admins ?? const [];
  final filter = ref.watch(adminFilterProvider);
  return [
    for (final admin in admins)
      if ((filter.status == null ||
              admin.isActive == (filter.status == AccountStatus.active)) &&
          admin.matches(filter.query))
        admin,
  ];
});
