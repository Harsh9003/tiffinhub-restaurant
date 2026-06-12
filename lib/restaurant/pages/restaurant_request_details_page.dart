import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RestaurantRequestDetailsPage extends StatefulWidget {
  const RestaurantRequestDetailsPage({
    super.key,
    required this.requestId,
    required this.restaurantId,
  });

  final String requestId;
  final String restaurantId;

  @override
  State<RestaurantRequestDetailsPage> createState() => _RestaurantRequestDetailsPageState();
}

class _RestaurantRequestDetailsPageState extends State<RestaurantRequestDetailsPage> {
  static const Color _bg = Color(0xFFF8FAFC);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _purple = Color(0xFF6D3DEB);
  static const Color _text = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  bool _isSaving = false;

  DocumentReference<Map<String, dynamic>> get _requestRef => FirebaseFirestore.instance
      .collection('subscription_requests')
      .doc(widget.requestId);

  String _read(Map<String, dynamic> data, List<String> keys, {String fallback = 'Not available'}) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return fallback;
  }

  Map<String, dynamic> _readMap(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  String _joinClean(List<dynamic> parts, {String fallback = 'Not available'}) {
    final text = parts
        .where((e) => e != null && e.toString().trim().isNotEmpty)
        .map((e) => e.toString().trim())
        .join(', ');
    return text.isEmpty ? fallback : text;
  }

  int _readInt(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return 0;
  }

  Future<void> _approveRequest(Map<String, dynamic> data) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final restaurantSnapshot = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .get();

      final restaurantData = restaurantSnapshot.data() ?? <String, dynamic>{};

      String readRestaurant(List<String> keys) {
        for (final key in keys) {
          final value = restaurantData[key];
          if (value != null && value.toString().trim().isNotEmpty) {
            return value.toString().trim();
          }
        }
        return '';
      }

      await _requestRef.update({
        'status': 'restaurant_approved_payment_pending',
        'requestStatus': 'restaurant_approved_payment_pending',
        'restaurantAction': 'approved',
        'restaurantApproved': true,
        'paymentStatus': 'payment_pending',
        'paymentMode': 'not_selected',
        'paymentOptions': {
          'onlineUpi': true,
          'cashOnDelivery': true,
        },
        'restaurantUpiId': readRestaurant(['upiId', 'upiID', 'upi', 'businessUpiId']),
        'restaurantQrCodeUrl': readRestaurant(['qrCodeUrl', 'qrUrl', 'upiQrUrl']),
        'restaurantAccountName': readRestaurant(['accountHolder', 'accountHolderName', 'businessName', 'restaurantName', 'name']),
        'approvedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'restaurantId': widget.restaurantId,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request approved. Customer can now complete payment.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Approval failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showRejectDialog() async {
    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Reject Request'),
          content: TextField(
            controller: controller,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Rejection reason',
              hintText: 'Mention why this request cannot be accepted.',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isEmpty) return;
                Navigator.pop(context, text);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );

    if (reason == null || reason.trim().isEmpty) return;
    await _rejectRequest(reason.trim());
  }

  Future<void> _rejectRequest(String reason) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      await _requestRef.update({
        'status': 'rejected_by_restaurant',
        'requestStatus': 'rejected_by_restaurant',
        'restaurantAction': 'rejected',
        'restaurantApproved': false,
        'rejectionReason': reason,
        'rejectedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'restaurantId': widget.restaurantId,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request rejected.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reject failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _requestRef.snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _bg,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (data == null) {
          return Scaffold(
            backgroundColor: _bg,
            appBar: AppBar(backgroundColor: _bg, title: const Text('Request Details')),
            body: const Center(child: Text('Request not found.')),
          );
        }

        final customerName = _read(data, ['customerName', 'userName', 'name'], fallback: 'Customer');
        final customerEmail = _read(data, ['customerEmail', 'email'], fallback: '');
        final addressSnapshot = _readMap(data, 'addressSnapshot');
        final phone = _read(
          data,
          ['customerPhone', 'phone', 'mobile'],
          fallback: _read(addressSnapshot, ['phone', 'receiverPhone', 'mobile'], fallback: 'Not available'),
        );
        final receiverName = _read(addressSnapshot, ['receiverName', 'name'], fallback: customerName);
        final addressType = _read(addressSnapshot, ['type', 'label', 'addressType'], fallback: 'Delivery Address');
        final planName = _read(data, ['planName', 'planTitle', 'selectedPlan'], fallback: 'Selected Plan');
        final mealType = _read(data, ['mealType', 'selectedMealType'], fallback: 'Not selected');
        final amount = _readInt(data, ['totalAmount', 'amount', 'price', 'planPrice']);
        final quantity = _readInt(data, ['quantity', 'tiffinCount']);
        final lunchSlot = _read(data, ['lunchSlot', 'selectedLunchSlot'], fallback: 'Not selected');
        final dinnerSlot = _read(data, ['dinnerSlot', 'selectedDinnerSlot'], fallback: 'Not selected');
        final lunchMode = _read(data, ['lunchServiceMode', 'serviceModeLunch', 'serviceMode'], fallback: 'Not selected');
        final dinnerMode = _read(data, ['dinnerServiceMode', 'serviceModeDinner', 'serviceMode'], fallback: 'Not selected');
        final address = _joinClean(
          [
            addressSnapshot['addressLine'],
            addressSnapshot['flat'],
            addressSnapshot['houseNo'],
            addressSnapshot['landmark'],
            addressSnapshot['city'],
            addressSnapshot['pincode'],
          ],
          fallback: _read(data, ['deliveryAddress', 'address', 'selectedAddress', 'fullAddress'], fallback: 'Not available'),
        );
        final instructions = _read(data, ['specialInstructions', 'instructions', 'note'], fallback: 'No special instructions');
        final status = _read(data, ['status', 'requestStatus'], fallback: 'request_pending');
        final isPending = status == 'request_pending';

        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            elevation: 0,
            title: const Text('Request Details', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSaving || !isPending ? null : _showRejectDialog,
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isSaving || !isPending ? null : () => _approveRequest(data),
                      icon: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_rounded),
                      label: Text(isPending ? 'Approve' : 'Already Reviewed'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _orange,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _HeaderCard(
                customerName: customerName,
                status: status,
                amount: amount,
                planName: planName,
                mealType: mealType,
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Customer Details',
                children: [
                  _DetailRow(label: 'Name', value: customerName),
                  _DetailRow(label: 'Receiver', value: receiverName),
                  if (customerEmail.isNotEmpty) _DetailRow(label: 'Email', value: customerEmail),
                  _DetailRow(label: 'Phone', value: phone),
                ],
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Plan Details',
                children: [
                  _DetailRow(label: 'Plan', value: planName),
                  _DetailRow(label: 'Meal Type', value: mealType),
                  _DetailRow(label: 'Quantity', value: quantity <= 0 ? '1' : quantity.toString()),
                  _DetailRow(label: 'Amount', value: amount <= 0 ? 'Not available' : '₹$amount'),
                ],
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Service & Time Slots',
                children: [
                  _DetailRow(label: 'Lunch Mode', value: lunchMode),
                  _DetailRow(label: 'Lunch Time', value: lunchSlot),
                  _DetailRow(label: 'Dinner Mode', value: dinnerMode),
                  _DetailRow(label: 'Dinner Time', value: dinnerSlot),
                ],
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Delivery Address',
                children: [
                  _DetailRow(label: 'Type', value: addressType),
                  _DetailRow(label: 'Address', value: address),
                ],
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Special Instructions',
                children: [
                  Text(
                    instructions,
                    style: const TextStyle(color: _muted, fontWeight: FontWeight.w700, height: 1.35),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E8),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFFD9BD)),
                ),
                child: const Text(
                  'Approve only if this address and selected service modes are available in your delivery/service area. After approval, the customer will see payment details.',
                  style: TextStyle(color: Color(0xFF7B6250), fontWeight: FontWeight.w800, height: 1.35),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.customerName,
    required this.status,
    required this.amount,
    required this.planName,
    required this.mealType,
  });

  final String customerName;
  final String status;
  final int amount;
  final String planName;
  final String mealType;

  @override
  Widget build(BuildContext context) {
    final initial = customerName.trim().isEmpty ? 'C' : customerName.trim()[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFF6A00), Color(0xFFFF9A1F)]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withOpacity(.20),
            child: Text(initial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                const SizedBox(height: 5),
                Text('$planName • $mealType', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text(amount <= 0 ? status : '₹$amount • $status', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _RestaurantRequestDetailsPageState._border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(color: _RestaurantRequestDetailsPageState._muted, fontWeight: FontWeight.w800, fontSize: 12)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(value, style: const TextStyle(color: _RestaurantRequestDetailsPageState._text, fontWeight: FontWeight.w900, height: 1.25))),
        ],
      ),
    );
  }
}
