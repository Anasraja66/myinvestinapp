class PropertyOwner {
  final String id;
  final String name;
  final String role;
  final String phone;
  final String agencyName;
  final String companyName;
  final String avatarUrl;
  final bool agentVerified;
  final bool proofVerified;
  final double agentRating;

  const PropertyOwner({
    required this.id,
    required this.name,
    required this.role,
    this.phone = '',
    this.agencyName = '',
    this.companyName = '',
    this.avatarUrl = '',
    this.agentVerified = false,
    this.proofVerified = false,
    this.agentRating = 4.8,
  });

  factory PropertyOwner.fromJson(Map<String, dynamic> json) {
    return PropertyOwner(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? 'MyInvestIn Partner'}',
      role: '${json['role'] ?? 'agent'}',
      phone: '${json['phone'] ?? ''}',
      agencyName: '${json['agency_name'] ?? ''}',
      companyName: '${json['company_name'] ?? ''}',
      avatarUrl: '${json['avatar_url'] ?? ''}',
      agentVerified: json['agent_verified'] == true || json['agent_verified'] == 1,
      proofVerified: json['proof_verified'] == true || json['proof_verified'] == 1,
      agentRating: (json['agent_rating'] as num?)?.toDouble() ?? 4.8,
    );
  }
}

class PropertyItem {
  final int id;
  final String title;
  final String description;
  final String address;
  final String postcode;
  final String city;
  final String area;
  final double price;
  final String currency;
  final String listingIntent;
  final String type;
  final int bedrooms;
  final int bathrooms;
  final String tenure;
  final String epcRating;
  final String councilTaxBand;
  final double? latitude;
  final double? longitude;
  final List<String> images;
  final List<String> sourcingTags;
  final Map<String, dynamic> features;
  final PropertyOwner? owner;
  final bool isApproved;
  final bool isAvailable;
  final String status;

  const PropertyItem({
    required this.id,
    required this.title,
    required this.description,
    required this.address,
    required this.postcode,
    required this.city,
    required this.area,
    required this.price,
    required this.currency,
    required this.listingIntent,
    required this.type,
    required this.bedrooms,
    required this.bathrooms,
    required this.tenure,
    required this.epcRating,
    required this.councilTaxBand,
    this.latitude,
    this.longitude,
    this.images = const [],
    this.sourcingTags = const [],
    this.features = const {},
    this.owner,
    this.isApproved = true,
    this.isAvailable = true,
    this.status = 'live',
  });

  bool get isRent => listingIntent.toLowerCase() == 'rent';

  int get sizeSqft => (features['size_sqft'] as num?)?.toInt() ?? 0;

  int? get aiMatchScore => (features['ai_deal_score'] as num?)?.toInt();

  double? get grossYield =>
      (features['gross_yield'] as num?)?.toDouble() ??
      (features['yield'] as num?)?.toDouble();

  double? get estPrice => (features['est_price'] as num?)?.toDouble();

  double? get estimatedRent => (features['estimated_rent'] as num?)?.toDouble();

  String get priceQualifier =>
      '${features['price_qualifier'] ?? (isRent ? 'pcm' : 'Guide Price')}';

  String get floorplanUrl => '${features['floorplan_url'] ?? ''}';

  int? get receptions => (features['receptions'] as num?)?.toInt();

  double? get floorAreaSqm => (features['floor_area'] as num?)?.toDouble();

  List<String> get amenities {
    final raw = features['amenities'];
    if (raw is List) return raw.map((e) => '$e').toList();
    return const [];
  }

  String get formattedPrice {
    final symbol = currency == 'GBP' ? '£' : '$currency ';
    final intVal = price.round();
    final str = intVal.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return isRent ? '$symbol$str pcm' : '$symbol$str';
  }

  factory PropertyItem.fromJson(Map<String, dynamic> json, {String baseUrl = ''}) {
    final featuresMap = (json['features'] is Map<String, dynamic>)
        ? Map<String, dynamic>.from(json['features'] as Map<String, dynamic>)
        : <String, dynamic>{};

    final imgs = <String>[];
    final rawImages = json['images'];
    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is Map && item['url'] != null) {
          imgs.add(_resolveMediaUrl('${item['url']}', baseUrl));
        } else if (item is String) {
          imgs.add(_resolveMediaUrl(item, baseUrl));
        }
      }
    }
    if (imgs.isEmpty && featuresMap['image_url'] != null) {
      imgs.add(_resolveMediaUrl('${featuresMap['image_url']}', baseUrl));
    }

    final tags = <String>[];
    if (json['sourcing_tags'] is List) {
      tags.addAll((json['sourcing_tags'] as List).map((e) => '$e'));
    }

    return PropertyItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: '${json['title'] ?? 'Property Listing'}',
      description: '${json['description'] ?? ''}',
      address: '${json['address'] ?? ''}',
      postcode: '${json['postcode'] ?? ''}',
      city: '${json['city'] ?? ''}',
      area: '${json['area'] ?? json['city'] ?? ''}',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: '${json['currency'] ?? 'GBP'}',
      listingIntent: '${json['listing_intent'] ?? 'sale'}',
      type: '${json['type'] ?? 'Apartment'}',
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 0,
      tenure: '${json['tenure'] ?? featuresMap['tenure'] ?? 'Freehold'}',
      epcRating: '${json['epc_rating'] ?? featuresMap['epc_rating'] ?? 'C'}',
      councilTaxBand:
          '${json['council_tax_band'] ?? featuresMap['council_tax_band'] ?? 'C'}',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      images: imgs,
      sourcingTags: tags,
      features: featuresMap,
      owner: json['owner'] is Map<String, dynamic>
          ? PropertyOwner.fromJson(json['owner'] as Map<String, dynamic>)
          : null,
      isApproved: json['is_approved'] == true || json['is_approved'] == 1,
      isAvailable: json['is_available'] != false && json['is_available'] != 0,
      status: '${json['status'] ?? 'live'}',
    );
  }

  static String _resolveMediaUrl(String raw, String baseUrl) {
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (baseUrl.isEmpty) return raw;
    final cleanBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$cleanBase$cleanPath';
  }
}
