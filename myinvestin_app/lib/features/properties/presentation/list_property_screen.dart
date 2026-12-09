import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_screen.dart';

class ListPropertyScreen extends StatefulWidget {
  final AppState appState;

  const ListPropertyScreen({super.key, required this.appState});

  @override
  State<ListPropertyScreen> createState() => _ListPropertyScreenState();
}

class _ListPropertyScreenState extends State<ListPropertyScreen> {
  static const _draftKey = 'mi_listing_draft';

  int _step = 0;
  String _sellerRole = 'owner';
  String _intent = 'sale';
  String _propertyType = 'Apartment';
  String _tenure = 'Freehold';
  String _epc = 'C';
  String _councilBand = 'C';

  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _bedsCtrl = TextEditingController(text: '2');
  final _bathsCtrl = TextEditingController(text: '1');
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Manchester');
  final _postcodeCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _receptionsCtrl = TextEditingController();
  final _floorAreaCtrl = TextEditingController();
  final _estRentCtrl = TextEditingController();

  final List<String> _photoPaths = [];
  String? _evidenceDocPath;
  String? _evidenceDocName;
  double? _lat;
  double? _lng;
  bool _confirmedAuthority = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _bedsCtrl.dispose();
    _bathsCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _postcodeCtrl.dispose();
    _descCtrl.dispose();
    _receptionsCtrl.dispose();
    _floorAreaCtrl.dispose();
    _estRentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftKey);
    if (raw == null) return;
    final d = jsonDecode(raw) as Map<String, dynamic>;
    setState(() {
      _sellerRole = '${d['sellerRole'] ?? 'owner'}';
      _intent = '${d['intent'] ?? 'sale'}';
      _propertyType = '${d['propertyType'] ?? 'Apartment'}';
      _titleCtrl.text = '${d['title'] ?? ''}';
      _priceCtrl.text = '${d['price'] ?? ''}';
      _bedsCtrl.text = '${d['beds'] ?? '2'}';
      _bathsCtrl.text = '${d['baths'] ?? '1'}';
      _addressCtrl.text = '${d['address'] ?? ''}';
      _cityCtrl.text = '${d['city'] ?? 'Manchester'}';
      _postcodeCtrl.text = '${d['postcode'] ?? ''}';
      _descCtrl.text = '${d['desc'] ?? ''}';
      _receptionsCtrl.text = '${d['receptions'] ?? ''}';
      _floorAreaCtrl.text = '${d['floorArea'] ?? ''}';
      _estRentCtrl.text = '${d['estRent'] ?? ''}';
    });
  }

  Future<void> _saveDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _draftKey,
      jsonEncode({
        'sellerRole': _sellerRole,
        'intent': _intent,
        'propertyType': _propertyType,
        'title': _titleCtrl.text,
        'price': _priceCtrl.text,
        'beds': _bedsCtrl.text,
        'baths': _bathsCtrl.text,
        'address': _addressCtrl.text,
        'city': _cityCtrl.text,
        'postcode': _postcodeCtrl.text,
        'desc': _descCtrl.text,
        'receptions': _receptionsCtrl.text,
        'floorArea': _floorAreaCtrl.text,
        'estRent': _estRentCtrl.text,
      }),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Draft saved locally (photos/docs are attached at submit).',
          ),
        ),
      );
    }
  }

  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 85);
    if (files.isNotEmpty) {
      setState(() => _photoPaths.addAll(files.map((f) => f.path)));
    }
  }

  Future<void> _pickEvidence() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (res != null && res.files.single.path != null) {
      setState(() {
        _evidenceDocPath = res.files.single.path;
        _evidenceDocName = res.files.single.name;
      });
    }
  }

  Future<void> _geocodePostcode() async {
    if (_postcodeCtrl.text.trim().isEmpty) return;
    try {
      final geo =
          await widget.appState.api.lookupPostcode(_postcodeCtrl.text.trim());
      setState(() {
        _lat = geo.latitude;
        _lng = geo.longitude;
        if (_cityCtrl.text.trim().isEmpty) _cityCtrl.text = geo.city;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Location found: ${geo.city} (${geo.latitude.toStringAsFixed(3)}, ${geo.longitude.toStringAsFixed(3)})',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _submit() async {
    if (!widget.appState.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to submit your listing.')),
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AuthScreen(appState: widget.appState),
        ),
      );
      return;
    }

    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (_titleCtrl.text.trim().isEmpty || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Property title and valid price required.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final prop = await widget.appState.api.createProperty({
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim().length >= 10
            ? _descCtrl.text.trim()
            : 'Listed via MyInvestIn mobile app.',
        'listing_intent': _intent,
        'type': _propertyType,
        'price': price,
        'bedrooms': int.tryParse(_bedsCtrl.text.trim()) ?? 2,
        'bathrooms': int.tryParse(_bathsCtrl.text.trim()) ?? 1,
        'address': _addressCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'postcode': _postcodeCtrl.text.trim(),
        'currency': 'GBP',
        'tenure': _tenure,
        'epc_rating': _epc,
        'council_tax_band': _councilBand,
        'latitude': _lat,
        'longitude': _lng,
        'sourcing_tags': [
          _sellerRole == 'agent' ? 'Agent Listed' : 'Direct Owner'
        ],
        'features': {
          if (int.tryParse(_receptionsCtrl.text.trim()) != null)
            'receptions': int.parse(_receptionsCtrl.text.trim()),
          if (double.tryParse(_floorAreaCtrl.text.trim()) != null)
            'floor_area': double.parse(_floorAreaCtrl.text.trim()),
          if (double.tryParse(_estRentCtrl.text.trim()) != null)
            'estimated_rent': double.parse(_estRentCtrl.text.trim()),
        },
      });

      if (_photoPaths.isNotEmpty) {
        await widget.appState.api.uploadPropertyImages(prop.id, _photoPaths);
      }
      if (_evidenceDocPath != null) {
        await widget.appState.api
            .uploadListingEvidence(prop.id, _evidenceDocPath!);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
      await widget.appState.refreshProperties();

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Listing #${prop.id} submitted for Admin approval!',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('List Your Property'),
        actions: [
          TextButton(
            onPressed: _saveDraft,
            child: const Text(
              'Save draft',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Get the right buyers & tenants with MyInvestIn',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(
              4,
              (i) => Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i <= _step ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Step ${_step + 1} of 4 — ${[
              'Property basics',
              'Photos & verification',
              'Additional facts',
              'Review & submit',
            ][_step]}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          if (_step == 0) _buildStep1(),
          if (_step == 1) _buildStep2(),
          if (_step == 2) _buildStep3(),
          if (_step == 3) _buildStep4(),
          const SizedBox(height: 22),
          Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step--),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: ElevatedButton(
                  onPressed: (_submitting || (_step == 3 && !_confirmedAuthority))
                      ? null
                      : () {
                          if (_step < 3) {
                            setState(() => _step++);
                          } else {
                            _submit();
                          }
                        },
                  child: _submitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_step < 3 ? 'Continue  →' : 'Submit Listing'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'owner', label: Text('Property owner')),
            ButtonSegment(value: 'agent', label: Text('Estate agent')),
          ],
          selected: {_sellerRole},
          onSelectionChanged: (v) => setState(() => _sellerRole = v.first),
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'sale', label: Text('For Sale')),
            ButtonSegment(value: 'rent', label: Text('For Rent')),
          ],
          selected: {_intent},
          onSelectionChanged: (v) => setState(() => _intent = v.first),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(
            labelText: 'Property Title *',
            hintText: 'e.g. 3 Bed House in Manchester',
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _propertyType,
          decoration: const InputDecoration(labelText: 'Property Type *'),
          items: const [
            'Apartment',
            'Semi-Detached',
            'Detached',
            'Terraced',
            'Bungalow',
            'Commercial',
            'Land',
          ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: (v) => setState(() => _propertyType = v ?? 'Apartment'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _priceCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText:
                _intent == 'rent' ? 'Monthly Rent (£) *' : 'Asking Price (£) *',
            prefixIcon: const Icon(Icons.currency_pound),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _bedsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bedrooms *'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _bathsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bathrooms *'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _addressCtrl,
          decoration: const InputDecoration(labelText: 'Street Address *'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _cityCtrl,
                decoration: const InputDecoration(labelText: 'City *'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _postcodeCtrl,
                decoration: const InputDecoration(labelText: 'Postcode *'),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _geocodePostcode,
            icon: const Icon(Icons.my_location, size: 17),
            label: const Text('Find postcode location'),
          ),
        ),
        TextField(
          controller: _descCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Description *',
            hintText: 'Key highlights, yield potential, transport links...',
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickPhotos,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                const Icon(Icons.camera_alt_outlined,
                    size: 36, color: AppColors.primary),
                const SizedBox(height: 8),
                const Text(
                  'Upload Property Photos',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  '${_photoPaths.length} photo(s) selected • JPG, PNG, WebP (max 10 MB)',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _pickEvidence,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                const Icon(Icons.verified_user_outlined,
                    size: 32, color: AppColors.primary),
                const SizedBox(height: 8),
                Text(
                  _sellerRole == 'agent'
                      ? 'Upload Authority to Act (PDF/Image)'
                      : 'Upload Proof of Ownership (PDF/Image)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  _evidenceDocName ??
                      'Stored privately for staff verification (max 10 MB)',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          initialValue: _tenure,
          decoration: const InputDecoration(labelText: 'Tenure'),
          items: const ['Freehold', 'Leasehold', 'Share of Freehold']
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (v) => setState(() => _tenure = v ?? 'Freehold'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _epc,
          decoration: const InputDecoration(labelText: 'EPC Rating'),
          items: const ['A', 'B', 'C', 'D', 'E', 'F', 'G']
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (v) => setState(() => _epc = v ?? 'C'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _councilBand,
          decoration: const InputDecoration(labelText: 'Council Tax Band'),
          items: const ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H']
              .map((t) => DropdownMenuItem(value: t, child: Text('Band $t')))
              .toList(),
          onChanged: (v) => setState(() => _councilBand = v ?? 'C'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _receptionsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Reception rooms (opt)',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _floorAreaCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Floor area m² (opt)',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _estRentCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Seller-estimated monthly rent (£, optional)',
            prefixIcon: Icon(Icons.currency_pound),
          ),
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Container(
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
            'Ready to submit',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text('Title: ${_titleCtrl.text}'),
          Text(
              'Role: ${_sellerRole == 'agent' ? 'Estate Agent' : 'Property Owner'}'),
          Text('Intent: ${_intent == 'rent' ? 'To Rent' : 'For Sale'}'),
          Text('Price: £${_priceCtrl.text}'),
          Text('Location: ${_cityCtrl.text} (${_postcodeCtrl.text})'),
          if (_floorAreaCtrl.text.trim().isNotEmpty)
            Text('Floor area: ${_floorAreaCtrl.text.trim()} m²'),
          if (_estRentCtrl.text.trim().isNotEmpty)
            Text('Estimated rent: £${_estRentCtrl.text.trim()} pcm'),
          Text('Photos: ${_photoPaths.length} attached'),
          Text(
            'Verification Doc: ${_evidenceDocName ?? 'Optional in demo / required for review'}',
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: AppColors.primary,
            value: _confirmedAuthority,
            onChanged: (v) => setState(() => _confirmedAuthority = v ?? false),
            title: const Text(
              "I've reviewed the details and have authority to submit this listing.",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
