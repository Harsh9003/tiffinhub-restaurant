import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RestaurantProfilePage extends StatefulWidget {
  const RestaurantProfilePage({super.key, required this.restaurant});

  final dynamic restaurant;

  @override
  State<RestaurantProfilePage> createState() => _RestaurantProfilePageState();
}

class _RestaurantProfilePageState extends State<RestaurantProfilePage> {
  static const Color _bg = Color(0xFFF8FAFC);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _text = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late final TextEditingController _restaurantName;
  late final TextEditingController _ownerName;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _city;
  late final TextEditingController _address;
  late final TextEditingController _mapLink;
  late final TextEditingController _serviceArea;
  late final TextEditingController _deliveryRadius;
  late final TextEditingController _lunchSlots;
  late final TextEditingController _dinnerSlots;
  late final TextEditingController _weeklyOffDays;
  late final TextEditingController _cutoffTime;
  late final TextEditingController _upiId;
  late final TextEditingController _qrCodeUrl;
  late final TextEditingController _accountHolder;
  late final TextEditingController _fssaiNumber;
  late final TextEditingController _logoUrl;
  late final TextEditingController _coverImageUrl;
  late final TextEditingController _trialLunch;
  late final TextEditingController _trialDinner;
  late final TextEditingController _trialBoth;
  late final TextEditingController _weeklyLunch;
  late final TextEditingController _weeklyDinner;
  late final TextEditingController _weeklyBoth;
  late final TextEditingController _monthlyLunch;
  late final TextEditingController _monthlyDinner;
  late final TextEditingController _monthlyBoth;

  late String _foodType;
  late bool _delivery;
  late bool _pickup;
  late bool _dineIn;
  late bool _trialEnabled;
  late bool _weeklyEnabled;
  late bool _monthlyEnabled;

  String get _restaurantId => _get('id');

  @override
  void initState() {
    super.initState();
    _restaurantName = TextEditingController(text: _get('restaurantName'));
    _ownerName = TextEditingController(text: _get('ownerName'));
    _phone = TextEditingController(text: _get('phone'));
    _email = TextEditingController(text: _get('email'));
    _city = TextEditingController(text: _get('city'));
    _address = TextEditingController(text: _get('address'));
    _mapLink = TextEditingController(text: _get('googleMapLink'));
    _serviceArea = TextEditingController(text: _get('serviceAreaLabel', fallback: _get('serviceArea')));
    _deliveryRadius = TextEditingController(text: _get('deliveryRadiusKm', fallback: '5'));
    _lunchSlots = TextEditingController(text: _listText(_raw('lunchSlots')));
    _dinnerSlots = TextEditingController(text: _listText(_raw('dinnerSlots')));
    _weeklyOffDays = TextEditingController(text: _listText(_raw('weeklyOffDays')));
    _cutoffTime = TextEditingController(text: _get('orderCutoffTime'));
    _upiId = TextEditingController(text: _get('upiId'));
    _qrCodeUrl = TextEditingController(text: _get('qrCodeUrl'));
    _accountHolder = TextEditingController(text: _get('accountHolderName'));
    _fssaiNumber = TextEditingController(text: _get('fssaiNumber'));
    _logoUrl = TextEditingController(text: _get('logoUrl'));
    _coverImageUrl = TextEditingController(text: _get('coverImageUrl'));
    _trialLunch = TextEditingController(text: _get('trialLunchPrice'));
    _trialDinner = TextEditingController(text: _get('trialDinnerPrice'));
    _trialBoth = TextEditingController(text: _get('trialLunchDinnerPrice'));
    _weeklyLunch = TextEditingController(text: _get('weeklyLunchPrice'));
    _weeklyDinner = TextEditingController(text: _get('weeklyDinnerPrice'));
    _weeklyBoth = TextEditingController(text: _get('weeklyLunchDinnerPrice'));
    _monthlyLunch = TextEditingController(text: _get('monthlyLunchPrice'));
    _monthlyDinner = TextEditingController(text: _get('monthlyDinnerPrice'));
    _monthlyBoth = TextEditingController(text: _get('monthlyLunchDinnerPrice'));

    _foodType = _get('foodType', fallback: _get('vegType', fallback: 'Pure Veg'));
    if (!_foodTypes.contains(_foodType)) _foodType = 'Pure Veg';
    _delivery = _bool('isDeliveryAvailable', true);
    _pickup = _bool('isPickupAvailable', true);
    _dineIn = _bool('isDineInAvailable', false);
    _trialEnabled = _bool('trialPlanEnabled', true);
    _weeklyEnabled = _bool('weeklyPlanEnabled', false);
    _monthlyEnabled = _bool('monthlyPlanEnabled', true);
  }

  static const List<String> _foodTypes = ['Pure Veg', 'Veg & Non-Veg'];

  dynamic _raw(String key) {
    try {
      final value = widget.restaurant.toJson()[key];
      return value;
    } catch (_) {}
    try {
      return widget.restaurant[key];
    } catch (_) {}
    try {
      return switch (key) {
        'id' => widget.restaurant.id,
        'restaurantName' => widget.restaurant.restaurantName,
        'ownerName' => widget.restaurant.ownerName,
        'phone' => widget.restaurant.phone,
        'email' => widget.restaurant.email,
        'city' => widget.restaurant.city,
        'address' => widget.restaurant.address,
        'googleMapLink' => widget.restaurant.googleMapLink,
        'serviceAreaLabel' => widget.restaurant.serviceAreaLabel,
        'serviceArea' => widget.restaurant.serviceArea,
        'deliveryRadiusKm' => widget.restaurant.deliveryRadiusKm,
        'foodType' => widget.restaurant.foodType,
        'vegType' => widget.restaurant.vegType,
        'isDeliveryAvailable' => widget.restaurant.isDeliveryAvailable,
        'isPickupAvailable' => widget.restaurant.isPickupAvailable,
        'isDineInAvailable' => widget.restaurant.isDineInAvailable,
        'trialPlanEnabled' => widget.restaurant.trialPlanEnabled,
        'weeklyPlanEnabled' => widget.restaurant.weeklyPlanEnabled,
        'monthlyPlanEnabled' => widget.restaurant.monthlyPlanEnabled,
        'trialLunchPrice' => widget.restaurant.trialLunchPrice,
        'trialDinnerPrice' => widget.restaurant.trialDinnerPrice,
        'trialLunchDinnerPrice' => widget.restaurant.trialLunchDinnerPrice,
        'weeklyLunchPrice' => widget.restaurant.weeklyLunchPrice,
        'weeklyDinnerPrice' => widget.restaurant.weeklyDinnerPrice,
        'weeklyLunchDinnerPrice' => widget.restaurant.weeklyLunchDinnerPrice,
        'monthlyLunchPrice' => widget.restaurant.monthlyLunchPrice,
        'monthlyDinnerPrice' => widget.restaurant.monthlyDinnerPrice,
        'monthlyLunchDinnerPrice' => widget.restaurant.monthlyLunchDinnerPrice,
        'lunchSlots' => widget.restaurant.lunchSlots,
        'dinnerSlots' => widget.restaurant.dinnerSlots,
        'weeklyOffDays' => widget.restaurant.weeklyOffDays,
        'orderCutoffTime' => widget.restaurant.orderCutoffTime,
        'upiId' => widget.restaurant.upiId,
        'qrCodeUrl' => widget.restaurant.qrCodeUrl,
        'accountHolderName' => widget.restaurant.accountHolderName,
        'fssaiNumber' => widget.restaurant.fssaiNumber,
        'logoUrl' => widget.restaurant.logoUrl,
        'coverImageUrl' => widget.restaurant.coverImageUrl,
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  String _get(String key, {String fallback = ''}) {
    final value = _raw(key);
    if (value == null) return fallback;
    if (value is num) return value.toString();
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return value.toString().trim().isEmpty ? fallback : value.toString().trim();
  }

  bool _bool(String key, bool fallback) {
    final value = _raw(key);
    if (value is bool) return value;
    return fallback;
  }

  String _listText(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(', ');
    return value?.toString() ?? '';
  }

  List<String> _toList(String value) => value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  double _toNum(String value) => double.tryParse(value.trim()) ?? 0;

  Map<String, dynamic> _currentData() => {
        'restaurantName': _get('restaurantName'),
        'ownerName': _get('ownerName'),
        'phone': _get('phone'),
        'email': _get('email'),
        'city': _get('city'),
        'address': _get('address'),
        'googleMapLink': _get('googleMapLink'),
        'serviceArea': _get('serviceArea', fallback: _get('serviceAreaLabel')),
        'serviceAreaLabel': _get('serviceAreaLabel', fallback: _get('serviceArea')),
        'deliveryRadiusKm': _toNum(_get('deliveryRadiusKm', fallback: '0')),
        'foodType': _get('foodType', fallback: _get('vegType')),
        'vegType': _get('vegType', fallback: _get('foodType')),
        'isDeliveryAvailable': _bool('isDeliveryAvailable', false),
        'isPickupAvailable': _bool('isPickupAvailable', false),
        'isDineInAvailable': _bool('isDineInAvailable', false),
        'trialPlanEnabled': _bool('trialPlanEnabled', true),
        'weeklyPlanEnabled': _bool('weeklyPlanEnabled', false),
        'monthlyPlanEnabled': _bool('monthlyPlanEnabled', false),
        'trialLunchPrice': _toNum(_get('trialLunchPrice')),
        'trialDinnerPrice': _toNum(_get('trialDinnerPrice')),
        'trialLunchDinnerPrice': _toNum(_get('trialLunchDinnerPrice')),
        'weeklyLunchPrice': _toNum(_get('weeklyLunchPrice')),
        'weeklyDinnerPrice': _toNum(_get('weeklyDinnerPrice')),
        'weeklyLunchDinnerPrice': _toNum(_get('weeklyLunchDinnerPrice')),
        'monthlyLunchPrice': _toNum(_get('monthlyLunchPrice')),
        'monthlyDinnerPrice': _toNum(_get('monthlyDinnerPrice')),
        'monthlyLunchDinnerPrice': _toNum(_get('monthlyLunchDinnerPrice')),
        'lunchSlots': _raw('lunchSlots') is List ? _raw('lunchSlots') : _toList(_get('lunchSlots')),
        'dinnerSlots': _raw('dinnerSlots') is List ? _raw('dinnerSlots') : _toList(_get('dinnerSlots')),
        'weeklyOffDays': _raw('weeklyOffDays') is List ? _raw('weeklyOffDays') : _toList(_get('weeklyOffDays')),
        'orderCutoffTime': _get('orderCutoffTime'),
        'upiId': _get('upiId'),
        'qrCodeUrl': _get('qrCodeUrl'),
        'accountHolderName': _get('accountHolderName'),
        'fssaiNumber': _get('fssaiNumber'),
        'logoUrl': _get('logoUrl'),
        'coverImageUrl': _get('coverImageUrl'),
      };

  Map<String, dynamic> _proposedData() => {
        'restaurantName': _restaurantName.text.trim(),
        'ownerName': _ownerName.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
        'city': _city.text.trim(),
        'address': _address.text.trim(),
        'googleMapLink': _mapLink.text.trim(),
        'serviceArea': _serviceArea.text.trim(),
        'serviceAreaLabel': _serviceArea.text.trim(),
        'deliveryRadiusKm': _toNum(_deliveryRadius.text),
        'foodType': _foodType,
        'vegType': _foodType,
        'isDeliveryAvailable': _delivery,
        'isPickupAvailable': _pickup,
        'isDineInAvailable': _dineIn,
        'trialPlanEnabled': _trialEnabled,
        'weeklyPlanEnabled': _weeklyEnabled,
        'monthlyPlanEnabled': _monthlyEnabled,
        'trialLunchPrice': _toNum(_trialLunch.text),
        'trialDinnerPrice': _toNum(_trialDinner.text),
        'trialLunchDinnerPrice': _toNum(_trialBoth.text),
        'weeklyLunchPrice': _weeklyEnabled ? _toNum(_weeklyLunch.text) : 0,
        'weeklyDinnerPrice': _weeklyEnabled ? _toNum(_weeklyDinner.text) : 0,
        'weeklyLunchDinnerPrice': _weeklyEnabled ? _toNum(_weeklyBoth.text) : 0,
        'monthlyLunchPrice': _monthlyEnabled ? _toNum(_monthlyLunch.text) : 0,
        'monthlyDinnerPrice': _monthlyEnabled ? _toNum(_monthlyDinner.text) : 0,
        'monthlyLunchDinnerPrice': _monthlyEnabled ? _toNum(_monthlyBoth.text) : 0,
        'lunchSlots': _toList(_lunchSlots.text),
        'dinnerSlots': _toList(_dinnerSlots.text),
        'weeklyOffDays': _toList(_weeklyOffDays.text),
        'orderCutoffTime': _cutoffTime.text.trim(),
        'upiId': _upiId.text.trim(),
        'qrCodeUrl': _qrCodeUrl.text.trim(),
        'accountHolderName': _accountHolder.text.trim(),
        'fssaiNumber': _fssaiNumber.text.trim(),
        'logoUrl': _logoUrl.text.trim(),
        'coverImageUrl': _coverImageUrl.text.trim(),
      };

  Future<void> _submitChangeRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_delivery && !_pickup && !_dineIn) {
      _message('Enable at least one service mode.');
      return;
    }
    if (!_weeklyEnabled && !_monthlyEnabled) {
      _message('Enable at least one plan: Weekly or Monthly.');
      return;
    }

    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final email = FirebaseAuth.instance.currentUser?.email;
      final request = {
        'restaurantId': _restaurantId,
        'ownerId': uid,
        'ownerEmail': email,
        'restaurantName': _restaurantName.text.trim(),
        'status': 'pending',
        'currentData': _currentData(),
        'proposedData': _proposedData(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('restaurant_profile_edit_requests').add(request);
      if (!mounted) return;
      _message('Profile change request submitted for admin review.');
      Navigator.pop(context);
    } catch (e) {
      _message('Unable to submit changes. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  @override
  void dispose() {
    for (final c in [
      _restaurantName,
      _ownerName,
      _phone,
      _email,
      _city,
      _address,
      _mapLink,
      _serviceArea,
      _deliveryRadius,
      _lunchSlots,
      _dinnerSlots,
      _weeklyOffDays,
      _cutoffTime,
      _upiId,
      _qrCodeUrl,
      _accountHolder,
      _fssaiNumber,
      _logoUrl,
      _coverImageUrl,
      _trialLunch,
      _trialDinner,
      _trialBoth,
      _weeklyLunch,
      _weeklyDinner,
      _weeklyBoth,
      _monthlyLunch,
      _monthlyDinner,
      _monthlyBoth,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('Restaurant Profile', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _submitChangeRequest,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(_saving ? 'Submitting...' : 'Submit Changes for Admin Review'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            _StatusBanner(restaurantId: _restaurantId),
            const SizedBox(height: 12),
            _Section(title: 'Basic Information', icon: Icons.storefront_rounded, children: [
              _field(_restaurantName, 'Restaurant Name', required: true),
              _field(_ownerName, 'Owner Name', required: true),
              _field(_phone, 'Owner Phone', required: true, keyboard: TextInputType.phone),
              _field(_email, 'Business Email', keyboard: TextInputType.emailAddress),
              _field(_city, 'City', required: true),
              _field(_address, 'Full Restaurant Address', required: true, maxLines: 2),
              _field(_mapLink, 'Google Map Link'),
              _field(_serviceArea, 'Service Area Label', required: true),
              _field(_deliveryRadius, 'Delivery Radius KM', required: true, keyboard: TextInputType.number),
            ]),
            _Section(title: 'Food & Service Modes', icon: Icons.restaurant_rounded, children: [
              _dropdown('Food Type', _foodType, _foodTypes, (v) => setState(() => _foodType = v ?? 'Pure Veg')),
              _SwitchTile(title: 'Delivery', value: _delivery, onChanged: (v) => setState(() => _delivery = v)),
              _SwitchTile(title: 'Self Pickup', value: _pickup, onChanged: (v) => setState(() => _pickup = v)),
              _SwitchTile(title: 'Dine-In', value: _dineIn, onChanged: (v) => setState(() => _dineIn = v)),
            ]),
            _Section(title: 'Plans & Pricing', icon: Icons.payments_rounded, children: [
              _SwitchTile(title: 'Trial Plan', subtitle: 'Required', value: _trialEnabled, onChanged: null),
              _priceRow('Trial', _trialLunch, _trialDinner, _trialBoth, true),
              _SwitchTile(title: 'Weekly Plan', value: _weeklyEnabled, onChanged: (v) => setState(() => _weeklyEnabled = v)),
              if (_weeklyEnabled) _priceRow('Weekly', _weeklyLunch, _weeklyDinner, _weeklyBoth, true),
              _SwitchTile(title: 'Monthly Plan', value: _monthlyEnabled, onChanged: (v) => setState(() => _monthlyEnabled = v)),
              if (_monthlyEnabled) _priceRow('Monthly', _monthlyLunch, _monthlyDinner, _monthlyBoth, true),
            ]),
            _Section(title: 'Timings', icon: Icons.schedule_rounded, children: [
              _field(_lunchSlots, 'Lunch Slots', required: true, helper: 'Comma separated'),
              _field(_dinnerSlots, 'Dinner Slots', required: true, helper: 'Comma separated'),
              _field(_weeklyOffDays, 'Weekly Off Days', helper: 'Comma separated'),
              _field(_cutoffTime, 'Order Cut-off Time', required: true),
            ]),
            _Section(title: 'Payment & Verification', icon: Icons.verified_rounded, children: [
              _field(_accountHolder, 'Account / Business Name', required: true),
              _field(_upiId, 'Restaurant UPI ID', required: true),
              _field(_qrCodeUrl, 'QR Code Image URL'),
              _field(_fssaiNumber, 'FSSAI Number'),
            ]),
            _Section(title: 'Media', icon: Icons.image_rounded, children: [
              _field(_logoUrl, 'Logo Image URL'),
              _field(_coverImageUrl, 'Cover Image URL'),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, TextEditingController lunch, TextEditingController dinner, TextEditingController both, bool enabled) {
    return Row(
      children: [
        Expanded(child: _field(lunch, '$label Lunch', required: enabled, keyboard: TextInputType.number)),
        const SizedBox(width: 8),
        Expanded(child: _field(dinner, '$label Dinner', required: enabled, keyboard: TextInputType.number)),
        const SizedBox(width: 8),
        Expanded(child: _field(both, '$label Both', required: enabled, keyboard: TextInputType.number)),
      ],
    );
  }

  Widget _field(TextEditingController controller, String label, {bool required = false, int maxLines = 1, TextInputType? keyboard, String? helper}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null : null,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _orange, width: 1.2)),
        ),
      ),
    );
  }

  Widget _dropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        value: value,
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: onChanged,
        decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.restaurantId});
  final String restaurantId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('restaurant_profile_edit_requests')
          .where('restaurantId', isEqualTo: restaurantId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        final hasPending = (snapshot.data?.docs ?? []).isNotEmpty;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: hasPending ? const Color(0xFFFFF7ED) : const Color(0xFFEFFDF5),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: hasPending ? const Color(0xFFFED7AA) : const Color(0xFFBBF7D0)),
          ),
          child: Row(
            children: [
              Icon(hasPending ? Icons.pending_actions_rounded : Icons.verified_rounded, color: hasPending ? Colors.orange : Colors.green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasPending
                      ? 'Changes pending admin review. Your live public profile will update only after approval.'
                      : 'Live profile. Any change you submit will go to admin for review before becoming public.',
                  style: TextStyle(
                    color: hasPending ? const Color(0xFF9A3412) : const Color(0xFF166534),
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5E7EB))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, color: const Color(0xFFFF6A00)), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))]),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({required this.title, required this.value, required this.onChanged, this.subtitle});
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFFFF6A00),
    );
  }
}
