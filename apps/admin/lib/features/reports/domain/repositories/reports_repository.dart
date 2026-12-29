import 'package:boraq_shared/core/time/boraq_period.dart';

import '../entities/company_report.dart';

abstract interface class ReportsRepository {
  /// Reports on the trips departing in [period].
  Future<CompanyReport> loadReport(BoraqPeriod period);
}
