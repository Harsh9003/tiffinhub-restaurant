import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CashPaymentDetailsPage extends StatelessWidget {
  const CashPaymentDetailsPage({
    super.key,
    required this.requestId,
    required this.restaurantId,
  });

  final String requestId;
  final String restaurantId;

  static const Color _bg = Color(0xFFF8FAFC);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _text = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);
  static const Color _green = Color(0xFF16A34A);
  static const Color _blue = Color(0xFF2563EB);

  String _read(Map<String, dynamic> data, List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return fallback;
  }

  int _amount(Map<String, dynamic> data) {
    for (final key in ['amount', 'totalAmount', 'total', 'payableAmount', 'selectedAmount', 'planAmount', 'price']) {
      final value = data[key];
      if (value is int) return value;
      if (value is num) return value.toInt();

      final raw = value?.toString() ?? '';
      final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
      final parsed = double.tryParse(cleaned);
      if (parsed != null) return parsed.toInt();
    }
    return 0;
  }

  String _address(Map<String, dynamic> data) {
    final snapshot = data['addressSnapshot'];
    if (snapshot is Map) {
      final parts = [
        snapshot['label'],
        snapshot['receiverName'],
        snapshot['phone'],
        snapshot['addressLine'],
        snapshot['landmark'],
        snapshot['city'],
        snapshot['pincode'],
      ]
          .where((e) => e != null && e.toString().trim().isNotEmpty)
          .map((e) => e.toString().trim())
          .toList();

      if (parts.isNotEmpty) return parts.join(', ');
    }

    return _read(
      data,
      ['deliveryAddress', 'selectedAddress', 'address', 'fullAddress'],
      fallback: 'Not available',
    );
  }

  @override
  Widget build(BuildContext context) {
    final requestRef = FirebaseFirestore.instance
        .collection('subscription_requests')
        .doc(requestId);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text(
          'Cash Details',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: requestRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Request not found.'));
          }

          final data = snapshot.data!.data() ?? {};
          final customerName = _read(data, ['customerName', 'userName', 'name'], fallback: 'Customer');
          final receiverName = _read(data, ['receiverName'], fallback: _readFromAddress(data, 'receiverName', fallback: customerName));
          final phone = _read(data, ['customerPhone', 'phone'], fallback: _readFromAddress(data, 'phone', fallback: 'Not available'));
          final plan = _read(data, ['planName', 'plan'], fallback: 'Plan');
          final mealType = _read(data, ['mealType'], fallback: 'Meal');
          final paymentMode = _read(data, ['paymentMode', 'selectedPaymentMode'], fallback: 'Cash on Delivery');
          final status = _read(data, ['cashCollectionStatus', 'paymentStatus', 'status'], fallback: 'cash pending');
          final amount = _amount(data);

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              _HeaderCard(
                customerName: customerName,
                plan: plan,
                mealType: mealType,
                amount: amount,
              ),
              const SizedBox(height: 14),
              _InfoCard(
                title: 'Cash Payment Status',
                icon: Icons.payments_rounded,
                children: [
                  _InfoRow(label: 'Payment Mode', value: _pretty(paymentMode)),
                  _InfoRow(label: 'Amount to Collect', value: '₹$amount'),
                  _InfoRow(label: 'Current Status', value: _pretty(status)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFFEDD5)),
                    ),
                    child: const Text(
                      'Cash is not verified inside the restaurant app. Delivery partner will collect cash, verify customer OTP, upload delivery proof and then the plan will become active.',
                      style: TextStyle(
                        color: Color(0xFF9A3412),
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _InfoCard(
                title: 'Customer & Delivery',
                icon: Icons.person_pin_circle_rounded,
                children: [
                  _InfoRow(label: 'Customer', value: customerName),
                  _InfoRow(label: 'Receiver', value: receiverName),
                  _InfoRow(label: 'Phone', value: phone),
                  _InfoRow(label: 'Address', value: _address(data), multiline: true),
                ],
              ),
              const SizedBox(height: 14),
              _InfoCard(
                title: 'Next Action',
                icon: Icons.delivery_dining_rounded,
                children: [
                  _ActionTile(
                    icon: Icons.assignment_ind_rounded,
                    title: 'Assign Delivery Partner',
                    subtitle: 'Coming soon. Delivery partner app will handle OTP and cash collection.',
                    color: _blue,
                  ),
                  const SizedBox(height: 10),
                  _ActionTile(
                    icon: Icons.schedule_rounded,
                    title: 'Waiting for delivery verification',
                    subtitle: 'Do not activate the plan manually before cash collection and OTP verification.',
                    color: _green,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  String _readFromAddress(Map<String, dynamic> data, String key, {String fallback = ''}) {
    final snapshot = data['addressSnapshot'];
    if (snapshot is Map && snapshot[key] != null && snapshot[key].toString().trim().isNotEmpty) {
      return snapshot[key].toString().trim();
    }
    return fallback;
  }

  static String _pretty(String value) {
    if (value.trim().isEmpty) return 'Not available';
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.customerName,
    required this.plan,
    required this.mealType,
    required this.amount,
  });

  final String customerName;
  final String plan;
  final String mealType;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final initial = customerName.isNotEmpty ? customerName[0].toUpperCase() : 'C';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF6A00), Color(0xFFFFA31A)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6A00).withOpacity(.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 29,
            backgroundColor: Colors.white.withOpacity(.22),
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$plan • $mealType',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(.88),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '₹$amount',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CashPaymentDetailsPage._border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.035),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFFFEFE4),
                child: Icon(icon, color: CashPaymentDetailsPage._orange, size: 19),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: CashPaymentDetailsPage._text,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.multiline = false,
  });

  final String label;
  final String value;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    if (multiline) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: CashPaymentDetailsPage._muted, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: CashPaymentDetailsPage._text, fontWeight: FontWeight.w800, height: 1.35)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          SizedBox(
            width: 125,
            child: Text(label, style: const TextStyle(color: CashPaymentDetailsPage._muted, fontWeight: FontWeight.w800, fontSize: 12)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: CashPaymentDetailsPage._text, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(.06),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(.15)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withOpacity(.12),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(color: CashPaymentDetailsPage._muted, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
