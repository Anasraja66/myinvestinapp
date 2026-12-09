class SubscriptionPlan {
  final String id;
  final String name;
  final String roleTarget;
  final int amountPence;
  final String currency;
  final String interval;
  final String? badge;
  final String subtitle;
  final List<String> features;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.roleTarget,
    required this.amountPence,
    required this.currency,
    required this.interval,
    this.badge,
    required this.subtitle,
    required this.features,
  });

  String get formattedPrice {
    final symbol =
        currency.toLowerCase() == 'gbp' ? '£' : '${currency.toUpperCase()} ';
    final pounds = (amountPence / 100).round();
    return '$symbol$pounds/${interval == 'month' ? 'mo' : interval}';
  }

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: '${json['id'] ?? json['name'] ?? 'plan'}',
      name: '${json['name'] ?? 'Plan'}',
      roleTarget: '${json['role_target'] ?? 'investor'}',
      amountPence: (json['amount'] as num?)?.toInt() ?? 0,
      currency: '${json['currency'] ?? 'gbp'}',
      interval: '${json['interval'] ?? 'month'}',
      badge: json['badge'] as String?,
      subtitle: '${json['subtitle'] ?? ''}',
      features: (json['features'] as List?)?.map((e) => '$e').toList() ??
          const ['AI Property Finder', 'Premium property access', 'Priority support'],
    );
  }
}
