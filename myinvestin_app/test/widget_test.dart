import 'package:flutter_test/flutter_test.dart';
import 'package:myinvestin_app/core/utils/uk_calculators.dart';
import 'package:myinvestin_app/features/properties/models/property_item.dart';

void main() {
  test('UK SDLT first-time buyer vs additional property calculation', () {
    final ftbTax = UkCalculators.purchaseTax(
      price: 325000,
      jurisdiction: TaxJurisdiction.englandNi,
      tier: BuyerTier.firstTimeBuyer,
    );
    expect(ftbTax, 1250);

    final btlTax = UkCalculators.purchaseTax(
      price: 325000,
      jurisdiction: TaxJurisdiction.englandNi,
      tier: BuyerTier.additionalProperty,
    );
    expect(btlTax, greaterThan(ftbTax));
  });

  test('PropertyItem parses API JSON and resolves relative media URL', () {
    final item = PropertyItem.fromJson(
      {
        'id': 27,
        'title': 'Modern 2 Bed Flat',
        'description': 'High yield asset',
        'address': '14 Harbour Sq',
        'postcode': 'E14 9GE',
        'city': 'London',
        'price': 725000,
        'currency': 'GBP',
        'listing_intent': 'sale',
        'type': 'Apartment',
        'bedrooms': 2,
        'bathrooms': 2,
        'images': [
          {'url': '/media/properties/27/1.webp'}
        ],
        'features': {'ai_deal_score': 92, 'gross_yield': 5.2},
      },
      baseUrl: 'https://myinvestin.co.uk',
    );

    expect(item.id, 27);
    expect(item.aiMatchScore, 92);
    expect(
      item.images.first,
      'https://myinvestin.co.uk/media/properties/27/1.webp',
    );
  });
}
