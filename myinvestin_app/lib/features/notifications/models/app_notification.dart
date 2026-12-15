class AppNotificationItem {
  final int id;
  final String category;
  final String title;
  final String subtitle;
  final bool isRead;
  final String createdAt;

  const AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    return AppNotificationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      category: '${json['category'] ?? 'alert'}',
      title: '${json['title'] ?? ''}',
      subtitle: '${json['subtitle'] ?? ''}',
      isRead: json['is_read'] == true || json['is_read'] == 1,
      createdAt: '${json['created_at'] ?? ''}',
    );
  }

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      category: category,
      title: title,
      subtitle: subtitle,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
