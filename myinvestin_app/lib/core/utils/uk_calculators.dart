import 'dart:math';

enum TaxJurisdiction { englandNi, wales, scotland }

enum BuyerTier { standard, firstTimeBuyer, additionalProperty }

/// Pure-Dart financial calculators matching myinvestin.co.uk/property-details.
class UkCalculators {
  UkCalculators._();

  static double monthlyMortgagePayment({
    required double purchasePrice,
    required double deposit,
    required double annualInterestRatePct,
    required int termYears,
  }) {
    final loan = max(0.0, purchasePrice - deposit);
    if (loan <= 0 || termYears <= 0) return 0;
    final months = termYears * 12;
    if (annualInterestRatePct <= 0) return loan / months;
    final r = (annualInterestRatePct / 100) / 12;
    final factor = pow(1 + r, months);
    return loan * (r * factor) / (factor - 1);
  }

  static double purchaseTax({
    required double price,
    required TaxJurisdiction jurisdiction,
    required BuyerTier tier,
  }) {
    if (price <= 0) return 0;
    switch (jurisdiction) {
      case TaxJurisdiction.englandNi:
        return _calcSdlt(price, tier);
      case TaxJurisdiction.wales:
        return _calcLtt(price, tier);
      case TaxJurisdiction.scotland:
        return _calcLbtt(price, tier);
    }
  }

  static double _calcBands(double price, List<(double, double)> bands) {
    double tax = 0;
    double prev = 0;
    for (final (limit, rate) in bands) {
      if (price <= prev) break;
      final taxable = min(price, limit) - prev;
      if (taxable > 0) tax += taxable * rate;
      prev = limit;
    }
    return tax;
  }

  static double _calcSdlt(double price, BuyerTier tier) {
    if (tier == BuyerTier.firstTimeBuyer && price <= 500000) {
      return _calcBands(price, [
        (300000, 0.0),
        (500000, 0.05),
      ]);
    }
    final surcharge = tier == BuyerTier.additionalProperty ? 0.05 : 0.0;
    return _calcBands(price, [
      (125000, 0.0 + surcharge),
      (250000, 0.02 + surcharge),
      (925000, 0.05 + surcharge),
      (1500000, 0.10 + surcharge),
      (double.infinity, 0.12 + surcharge),
    ]);
  }

  static double _calcLtt(double price, BuyerTier tier) {
    if (tier == BuyerTier.additionalProperty) {
      return _calcBands(price, [
        (180000, 0.05),
        (250000, 0.085),
        (400000, 0.10),
        (750000, 0.125),
        (1500000, 0.15),
        (double.infinity, 0.17),
      ]);
    }
    return _calcBands(price, [
      (225000, 0.0),
      (400000, 0.06),
      (750000, 0.075),
      (1500000, 0.10),
      (double.infinity, 0.12),
    ]);
  }

  static double _calcLbtt(double price, BuyerTier tier) {
    final base = tier == BuyerTier.firstTimeBuyer
        ? _calcBands(price, [
            (175000, 0.0),
            (250000, 0.02),
            (325000, 0.05),
            (750000, 0.10),
            (double.infinity, 0.12),
          ])
        : _calcBands(price, [
            (145000, 0.0),
            (250000, 0.02),
            (325000, 0.05),
            (750000, 0.10),
            (double.infinity, 0.12),
          ]);
    final ads = tier == BuyerTier.additionalProperty ? price * 0.08 : 0.0;
    return base + ads;
  }
}
