/// A message to the signed-in user.
class AdminNotification {
  const AdminNotification({
    required this.id,
    required this.title,
    required this.content,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String content;
  final bool isRead;
  final DateTime createdAt;

  /// Whether [query] occurs in the title or content.
  bool matches(String query) =>
      '$title $content'.toLowerCase().contains(query.trim().toLowerCase());
}
