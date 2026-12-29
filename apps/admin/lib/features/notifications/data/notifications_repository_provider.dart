import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../domain/repositories/notifications_repository.dart';
import 'repositories/supabase_notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => SupabaseNotificationsRepository(ref.watch(supabaseClientProvider)),
);
