import '../../properties/models/property_item.dart';

class AiCompSale {
  final String address;
  final int price;
  final String date;
  final String type;

  const AiCompSale({
    required this.address,
    required this.price,
    required this.date,
    required this.type,
  });

  factory AiCompSale.fromJson(Map<String, dynamic> json) {
    return AiCompSale(
      address: '${json['address'] ?? ''}',
      price: (json['price'] as num?)?.toInt() ?? 0,
      date: '${json['date'] ?? ''}',
      type: '${json['type'] ?? ''}',
    );
  }
}

class AiAnalysisReport {
  final String postcode;
  final String address;
  final String propertyType;
  final String councilTaxBand;
  final String epcRating;
  final double? floorAreaSqm;
  final int? lastSoldPrice;
  final int? estimatedMarketValue;
  final double? rentalYieldPct;
  final List<String> dataSources;
  final List<AiCompSale> comps;
  final List<PropertyItem> matchedProperties;
  final String disclaimer;

  const AiAnalysisReport({
    required this.postcode,
    required this.address,
    required this.propertyType,
    required this.councilTaxBand,
    required this.epcRating,
    this.floorAreaSqm,
    this.lastSoldPrice,
    this.estimatedMarketValue,
    this.rentalYieldPct,
    this.dataSources = const [],
    this.comps = const [],
    this.matchedProperties = const [],
    this.disclaimer = '',
  });

  factory AiAnalysisReport.fromJson(Map<String, dynamic> json,
      {String baseUrl = ''}) {
    return AiAnalysisReport(
      postcode: '${json['postcode'] ?? ''}',
      address: '${json['address'] ?? ''}',
      propertyType: '${json['property_type'] ?? 'Property'}',
      councilTaxBand: '${json['council_tax_band'] ?? '-'}',
      epcRating: '${json['epc_rating'] ?? '-'}',
      floorAreaSqm: (json['floor_area_sqm'] as num?)?.toDouble(),
      lastSoldPrice: (json['last_sold_price'] as num?)?.toInt(),
      estimatedMarketValue: (json['estimated_market_value'] as num?)?.toInt(),
      rentalYieldPct: (json['rental_yield_pct'] as num?)?.toDouble(),
      dataSources:
          (json['data_sources'] as List?)?.map((e) => '$e').toList() ?? const [],
      comps: (json['comps'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(AiCompSale.fromJson)
              .toList() ??
          const [],
      matchedProperties: (json['matched_properties'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map((m) => PropertyItem.fromJson(m, baseUrl: baseUrl))
              .toList() ??
          const [],
      disclaimer: '${json['disclaimer'] ?? ''}',
    );
  }
}
