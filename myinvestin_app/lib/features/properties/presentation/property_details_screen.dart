import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/uk_calculators.dart';
import '../../../core/widgets/network_image_box.dart';
import '../../../core/widgets/property_card.dart';
import '../models/property_item.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final AppState appState;
  final PropertyItem property;

  const PropertyDetailsScreen({
    super.key,
    required this.appState,
    required this.property,
  });

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  late PropertyItem _property;
  final PageController _galleryCtrl = PageController();
  int _photoIndex = 0;
  int _tab = 0;
  List<PropertyItem> _related = const [];

  late double _deposit;
  double _interestRate = 4.75;
  final int _termYears = 25;
  TaxJurisdiction _jurisdiction = TaxJurisdiction.englandNi;
  BuyerTier _tier = BuyerTier.standard;

  @override
  void initState() {
    super.initState();
    _property = widget.property;
    _deposit = (_property.price * 0.25).roundToDouble();
    _loadLatestAndRelated();
  }

  @override
  void dispose() {
    _galleryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLatestAndRelated() async {
    try {
      final fresh = await widget.appState.api.fetchPropertyDetail(_property.id);
      if (mounted) setState(() => _property = fresh);
    } catch (_) {}

    try {
      final res = await widget.appState.api.fetchProperties(
        city: _property.city,
        listingIntent: _property.listingIntent,
        limit: 6,
      );
      if (mounted) {
        setState(() {
          _related =
              res.items.where((p) => p.id != _property.id).take(4).toList();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isSaved = widget.appState.savedIds.contains(_property.id);
    final photos = _property.images.isNotEmpty ? _property.images : [''];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppColors.surface,
            leading: _circleBtn(
              Icons.arrow_back,
              () => Navigator.pop(context),
            ),
            actions: [
              _circleBtn(
                Icons.share_outlined,
                () => Share.share(
                  '${_property.title} — ${_property.formattedPrice}\nhttps://myinvestin.co.uk/property-details?id=${_property.id}',
                ),
              ),
              _circleBtn(
                isSaved ? Icons.favorite : Icons.favorite_border,
                () => widget.appState.toggleSaved(_property.id),
                iconColor: isSaved ? AppColors.danger : AppColors.navy,
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _galleryCtrl,
                    itemCount: photos.length,
                    onPageChanged: (i) => setState(() => _photoIndex = i),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _openFullscreenGallery(photos, i),
                      child: NetworkImageBox(
                        url: photos[i],
                        height: 300,
                        radius: 0,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_property.isRent ? 'For Rent' : 'For Sale'} · Ref ${_property.id}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 14,
                    child: GestureDetector(
                      onTap: () => _openFullscreenGallery(photos, _photoIndex),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.linkInk.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.fullscreen,
                                color: Colors.white, size: 15),
                            const SizedBox(width: 4),
                            Text(
                              'View all ${photos.length} (${_photoIndex + 1}/${photos.length})',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (photos.length > 1) ...[
                    SizedBox(
                      height: 60,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: photos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final active = i == _photoIndex;
                          return GestureDetector(
                            onTap: () => _galleryCtrl.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                            ),
                            child: Container(
                              width: 78,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: active ? 2.2 : 1,
                                ),
                              ),
                              child: NetworkImageBox(
                                url: photos[i],
                                height: 60,
                                radius: 8,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _property.formattedPrice,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          _property.priceQualifier,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _property.title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.linkInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 17, color: AppColors.primary),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${_property.address}, ${_property.city} ${_property.postcode}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        StatPill(
                          icon: Icons.bed_outlined,
                          text: '${_property.bedrooms} Beds',
                        ),
                        StatPill(
                          icon: Icons.bathtub_outlined,
                          text: '${_property.bathrooms} Baths',
                        ),
                        StatPill(
                          icon: Icons.square_foot,
                          text: _property.sizeSqft > 0
                              ? '${_property.sizeSqft} sq ft'
                              : _property.type,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: ['Overview', 'Features', 'Location & Costs']
                        .asMap()
                        .entries
                        .map(
                          (e) => Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _tab = e.key),
                              child: Container(
                                padding: const EdgeInsets.only(bottom: 11),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: _tab == e.key
                                          ? AppColors.primary
                                          : AppColors.border,
                                      width: _tab == e.key ? 2.6 : 1,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  e.value,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _tab == e.key
                                        ? AppColors.primary
                                        : AppColors.muted,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  if (_tab == 0) _buildOverview(),
                  if (_tab == 1) _buildFeatures(),
                  if (_tab == 2) _buildLocationAndCosts(),
                  const SizedBox(height: 22),
                  if (_property.owner != null) _buildProviderCard(_property.owner!),
                  if (_related.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Related properties in ${_property.city}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._related.map(
                      (r) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: PropertyCard(
                          property: r,
                          isSaved: widget.appState.savedIds.contains(r.id),
                          onToggleSave: () => widget.appState.toggleSaved(r.id),
                          onTap: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PropertyDetailsScreen(
                                appState: widget.appState,
                                property: r,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openEnquirySheet(viewing: true),
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: const Text('Book Viewing'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _openEnquirySheet(viewing: false),
                  child: const Text('Enquire Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _property.description,
          style: const TextStyle(
            color: AppColors.mutedStrong,
            height: 1.55,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Material Information',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        _factCard([
          ('Tenure', _property.tenure),
          ('EPC Rating', _property.epcRating),
          ('Council Tax Band', _property.councilTaxBand),
          ('Property Type', _property.type),
          if (_property.receptions != null)
            ('Reception Rooms', '${_property.receptions}'),
          if (_property.floorAreaSqm != null)
            ('Floor Area', '${_property.floorAreaSqm!.toStringAsFixed(0)} m²'),
          if (_property.grossYield != null)
            (
              'Estimated Gross Yield',
              '${_property.grossYield!.toStringAsFixed(1)}%'
            ),
        ]),
        const SizedBox(height: 16),
        const Text(
          'Floorplan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        if (_property.floorplanUrl.isNotEmpty)
          GestureDetector(
            onTap: () => _openFullscreenGallery([_property.floorplanUrl], 0),
            child: NetworkImageBox(
              url: _property.floorplanUrl,
              height: 180,
              radius: 14,
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.architecture_outlined, color: AppColors.muted),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Floorplan not provided or unavailable. Ask the listing provider for a floorplan.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFeatures() {
    final amenities = _property.amenities;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (amenities.isEmpty)
          const Text(
            'Modern finishes, transport access and investment fundamentals.',
            style: TextStyle(color: AppColors.mutedStrong),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: amenities
                .map(
                  (a) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.tagBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Text(
                          a,
                          style: const TextStyle(
                            color: AppColors.chipText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _openReportSheet,
            icon: const Icon(Icons.flag_outlined, color: AppColors.danger),
            label: const Text(
              'Report this listing',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationAndCosts() {
    final monthly = UkCalculators.monthlyMortgagePayment(
      purchasePrice: _property.price,
      deposit: _deposit,
      annualInterestRatePct: _interestRate,
      termYears: _termYears,
    );
    final tax = _property.isRent
        ? 0.0
        : UkCalculators.purchaseTax(
            price: _property.price,
            jurisdiction: _jurisdiction,
            tier: _tier,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Location & Connectivity',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_property.address}, ${_property.city} ${_property.postcode} (supplied location may be approximate).',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${_property.address} ${_property.postcode}')}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.map_outlined, size: 17),
                    label: const Text('Open in Google Maps'),
                  ),
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse('https://checker.ofcom.org.uk/'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.wifi, size: 17),
                    label: const Text('Ofcom Broadband & Mobile'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!_property.isRent)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Costs & Repayments Calculator',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Deposit: £${_deposit.round()} (${((_deposit / (_property.price > 0 ? _property.price : 1)) * 100).round()}%)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Slider(
                  value: _deposit.clamp(0, _property.price),
                  min: 0,
                  max: _property.price > 0 ? _property.price : 100000,
                  divisions: 20,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _deposit = v),
                ),
                Text(
                  'Interest Rate: ${_interestRate.toStringAsFixed(2)}%  •  Term: $_termYears yrs',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                Slider(
                  value: _interestRate,
                  min: 2.0,
                  max: 9.0,
                  divisions: 28,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _interestRate = v),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Est. Monthly Repayment',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '£${monthly.round()}/mo',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'UK Purchase Tax (SDLT / LTT / LBTT)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<TaxJurisdiction>(
                  initialValue: _jurisdiction,
                  items: const [
                    DropdownMenuItem(
                      value: TaxJurisdiction.englandNi,
                      child: Text('England or Northern Ireland — SDLT'),
                    ),
                    DropdownMenuItem(
                      value: TaxJurisdiction.wales,
                      child: Text('Wales — LTT'),
                    ),
                    DropdownMenuItem(
                      value: TaxJurisdiction.scotland,
                      child: Text('Scotland — LBTT'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _jurisdiction = v);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<BuyerTier>(
                  initialValue: _tier,
                  items: const [
                    DropdownMenuItem(
                      value: BuyerTier.standard,
                      child: Text('Standard home mover'),
                    ),
                    DropdownMenuItem(
                      value: BuyerTier.firstTimeBuyer,
                      child: Text('First-time buyer'),
                    ),
                    DropdownMenuItem(
                      value: BuyerTier.additionalProperty,
                      child: Text('Additional property / BTL'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _tier = v);
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.goldTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Estimated Purchase Tax',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '£${tax.round()}',
                        style: const TextStyle(
                          color: AppColors.goldDark,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _factCard(List<(String, String)> rows) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: rows
            .map(
              (r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(r.$1, style: const TextStyle(color: AppColors.muted)),
                    Text(
                      r.$2,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildProviderCard(PropertyOwner owner) {
    final verified = owner.agentVerified || owner.proofVerified;
    final cleanPhone = owner.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final waDigits = owner.phone.replaceAll(RegExp(r'[^0-9]'), '');

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primaryTint,
                child: Text(
                  owner.name.isNotEmpty ? owner.name[0].toUpperCase() : 'M',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner.agencyName.isNotEmpty
                          ? owner.agencyName
                          : owner.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      verified ? 'Verified Partner' : 'Listing Provider',
                      style: TextStyle(
                        color: verified ? AppColors.success : AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (verified)
                const Icon(Icons.verified_rounded, color: AppColors.primary),
            ],
          ),
          if (cleanPhone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri.parse('tel:$cleanPhone')),
                    icon: const Icon(Icons.phone_outlined, size: 17),
                    label: const Text('Call Agent'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://wa.me/$waDigits?text=${Uri.encodeComponent('Hi, I am interested in ${_property.title} (Ref ${_property.id}).')}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.chat_outlined, size: 17),
                    label: const Text('WhatsApp'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openFullscreenGallery(List<String> photos, int initial) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullscreenGalleryPage(
          photos: photos,
          initialIndex: initial,
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap, {Color? iconColor}) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: CircleAvatar(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        child: IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: iconColor ?? AppColors.navy, size: 20),
        ),
      ),
    );
  }

  void _openEnquirySheet({required bool viewing}) {
    final user = widget.appState.currentUser;
    final nameCtrl = TextEditingController(text: user?.name ?? '');
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final msgCtrl = TextEditingController(
      text: viewing
          ? 'Hi, I would like to arrange a viewing for ${_property.title}.'
          : 'Hi, please send further investment details for ${_property.title}.',
    );
    bool sending = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  viewing ? 'Book a Viewing' : 'Send Enquiry',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Your Name *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'Email (optional)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Message *'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: sending
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          if (nameCtrl.text.trim().isEmpty ||
                              phoneCtrl.text.trim().isEmpty) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Name and phone number are required.'),
                              ),
                            );
                            return;
                          }
                          setModal(() => sending = true);
                          try {
                            final leadId =
                                await widget.appState.api.submitInquiry(
                              propertyId: _property.id,
                              buyerName: nameCtrl.text.trim(),
                              buyerPhone: phoneCtrl.text.trim(),
                              buyerEmail: emailCtrl.text.trim().isEmpty
                                  ? null
                                  : emailCtrl.text.trim(),
                              message: msgCtrl.text.trim(),
                            );
                            await widget.appState.refreshUserCollections();
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            messenger.showSnackBar(
                              SnackBar(
                                  content: Text('Enquiry sent! Ref: $leadId')),
                            );
                          } catch (e) {
                            setModal(() => sending = false);
                            messenger.showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        },
                  child: sending
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Send Enquiry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openReportSheet() {
    final reasonCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Report Listing',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Describe inaccurate pricing, availability, or issue',
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                if (reasonCtrl.text.trim().isEmpty) return;
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final ref = await widget.appState.api
                      .reportListing(_property.id, reasonCtrl.text.trim());
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    SnackBar(content: Text('Report submitted ($ref)')),
                  );
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullscreenGalleryPage extends StatefulWidget {
  final List<String> photos;
  final int initialIndex;

  const _FullscreenGalleryPage({
    required this.photos,
    required this.initialIndex,
  });

  @override
  State<_FullscreenGalleryPage> createState() => _FullscreenGalleryPageState();
}

class _FullscreenGalleryPageState extends State<_FullscreenGalleryPage> {
  late final PageController _ctrl;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _ctrl = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} of ${widget.photos.length}'),
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.photos.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: Center(
            child: Image.network(
              widget.photos[i],
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.broken_image,
                color: Colors.white54,
                size: 64,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
