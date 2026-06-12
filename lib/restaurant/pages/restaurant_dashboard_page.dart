import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:tiffinhub_restaurant/models/restaurant_model.dart';
import 'package:tiffinhub_restaurant/restaurant/services/restaurant_service.dart';

import 'cash_payment_details_page.dart';
import 'restaurant_auth_wrapper.dart';
import 'restaurant_profile_page.dart';
import 'restaurant_registration_page.dart';
import 'restaurant_request_details_page.dart';

class RestaurantDashboardPage extends StatelessWidget {
  const RestaurantDashboardPage({super.key});

  static const Color bg = Color(0xFFF8FAFC);
  static const Color orange = Color(0xFFFF6A00);
  static const Color purple = Color(0xFF6D3DEB);
  static const Color green = Color(0xFF16A34A);
  static const Color blue = Color(0xFF2563EB);
  static const Color text = Color(0xFF111827);
  static const Color muted = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RestaurantModel?>(
      stream: RestaurantService.watchMyRestaurant(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: bg,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final restaurant = snapshot.data;

        if (restaurant == null) {
          return const _RegistrationRequiredView();
        }

        if (!restaurant.isApproved || !restaurant.isActive) {
          return _PendingApprovalView(restaurant: restaurant);
        }

        return _RestaurantActionDashboard(restaurant: restaurant);
      },
    );
  }
}

class _RestaurantActionDashboard extends StatefulWidget {
  const _RestaurantActionDashboard({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  State<_RestaurantActionDashboard> createState() => _RestaurantActionDashboardState();
}

class _RestaurantActionDashboardState extends State<_RestaurantActionDashboard> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<List<_RequestRecord>> _requestsStream() {
    return FirebaseFirestore.instance
        .collection('subscription_requests')
        .where('restaurantId', isEqualTo: widget.restaurant.id)
        .snapshots()
        .map((snapshot) {
      final requests = snapshot.docs
          .map((doc) => _RequestRecord(id: doc.id, data: doc.data()))
          .where((request) => !request.isCancelled)
          .toList();

      requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return requests;
    });
  }

  List<_RequestRecord> _filter(List<_RequestRecord> source) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return source;

    return source.where((request) {
      return request.customerName.toLowerCase().contains(query) ||
          request.planName.toLowerCase().contains(query) ||
          request.mealType.toLowerCase().contains(query) ||
          request.paymentLabel.toLowerCase().contains(query) ||
          request.status.toLowerCase().contains(query) ||
          request.paymentStatus.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RestaurantDashboardPage.bg,
      body: SafeArea(
        child: StreamBuilder<List<_RequestRecord>>(
          stream: _requestsStream(),
          builder: (context, snapshot) {
            final all = snapshot.data ?? <_RequestRecord>[];
            final visible = _filter(all);

            final newRequests = visible.where((request) => request.isNewRequest).toList();
            final cashPending = visible.where((request) => request.isCashCollectionPending).toList();
            final onlinePending = visible.where((request) => request.isOnlineVerificationPending).toList();
            final activeCustomers = visible.where((request) => request.isActivePlan).toList();

            return RefreshIndicator(
              onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 250)),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                children: [
                  _TopHeader(restaurant: widget.restaurant),
                  const SizedBox(height: 14),
                  _SearchBox(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  ),
                  const SizedBox(height: 14),
                  _OverviewGrid(
                    newRequests: all.where((request) => request.isNewRequest).length,
                    cashPending: all.where((request) => request.isCashCollectionPending).length,
                    onlinePending: all.where((request) => request.isOnlineVerificationPending).length,
                    activeCustomers: all.where((request) => request.isActivePlan).length,
                  ),
                  if (_query.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${visible.length} result${visible.length == 1 ? '' : 's'} found',
                      style: const TextStyle(
                        color: RestaurantDashboardPage.muted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  _CashCollectionSection(
                    restaurant: widget.restaurant,
                    requests: cashPending,
                  ),
                  const SizedBox(height: 18),
                  _PendingRequestsSection(
                    restaurant: widget.restaurant,
                    requests: newRequests,
                  ),
                  const SizedBox(height: 18),
                  _OnlineVerificationSection(
                    restaurant: widget.restaurant,
                    requests: onlinePending,
                  ),
                  const SizedBox(height: 18),
                  _ActiveCustomersSection(requests: activeCustomers),
                  const SizedBox(height: 18),
                  _QuickActions(restaurant: widget.restaurant),
                  const SizedBox(height: 14),
                  const _NoteCard(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  const _TopHeader({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final restaurantName = restaurant.restaurantName.trim().isEmpty
        ? 'Restaurant'
        : restaurant.restaurantName.trim();
    final ownerName = restaurant.ownerName.trim().isNotEmpty
        ? restaurant.ownerName.trim()
        : (user?.displayName?.trim().isNotEmpty == true ? user!.displayName!.trim() : 'Restaurant Owner');
    final photoUrl = user?.photoURL?.trim() ?? '';
    final initial = ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'R';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                restaurantName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: RestaurantDashboardPage.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Owner: $ownerName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: RestaurantDashboardPage.muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RestaurantDashboardPage.border),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 9, color: RestaurantDashboardPage.green),
              SizedBox(width: 7),
              Text(
                'Active',
                style: TextStyle(
                  color: RestaurantDashboardPage.green,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          borderRadius: BorderRadius.circular(50),
          onTap: () => _showAccountSheet(context, restaurant),
          child: CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFFFFEFE4),
            backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
            child: photoUrl.isEmpty
                ? Text(
                    initial,
                    style: const TextStyle(
                      color: RestaurantDashboardPage.orange,
                      fontWeight: FontWeight.w900,
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

void _showAccountSheet(BuildContext context, RestaurantModel restaurant) {
  final user = FirebaseAuth.instance.currentUser;
  final ownerName = restaurant.ownerName.trim().isNotEmpty
      ? restaurant.ownerName.trim()
      : (user?.displayName?.trim().isNotEmpty == true ? user!.displayName!.trim() : 'Restaurant Owner');
  final email = user?.email ?? '';
  final photoUrl = user?.photoURL?.trim() ?? '';
  final initial = ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'R';

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.10),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFFFFEFE4),
                    backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                    child: photoUrl.isEmpty
                        ? Text(
                            initial,
                            style: const TextStyle(
                              color: RestaurantDashboardPage.orange,
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ownerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                        const SizedBox(height: 3),
                        Text(email.isEmpty ? restaurant.restaurantName : email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RestaurantDashboardPage.muted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              _AccountSheetItem(
                icon: Icons.storefront_rounded,
                title: 'My Restaurant',
                subtitle: 'View and request profile changes',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RestaurantProfilePage(restaurant: restaurant)),
                  );
                },
              ),
              _AccountSheetItem(
                icon: Icons.assignment_ind_rounded,
                title: 'Delivery Partner Requests',
                subtitle: 'Coming soon',
                onTap: () => Navigator.pop(sheetContext),
              ),
              _AccountSheetItem(
                icon: Icons.delivery_dining_rounded,
                title: 'Delivery Persons',
                subtitle: 'Coming soon',
                onTap: () => Navigator.pop(sheetContext),
              ),
              _AccountSheetItem(
                icon: Icons.logout_rounded,
                title: 'Logout',
                subtitle: 'Sign out from restaurant account',
                destructive: true,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await GoogleSignIn().signOut();
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const RestaurantAuthWrapper()),
                      (_) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AccountSheetItem extends StatelessWidget {
  const _AccountSheetItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Colors.red : RestaurantDashboardPage.text;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w900)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: destructive ? null : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search customer, plan, payment or status...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: RestaurantDashboardPage.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: RestaurantDashboardPage.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: RestaurantDashboardPage.orange, width: 1.4),
        ),
      ),
    );
  }
}

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({
    required this.newRequests,
    required this.cashPending,
    required this.onlinePending,
    required this.activeCustomers,
  });

  final int newRequests;
  final int cashPending;
  final int onlinePending;
  final int activeCustomers;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.08,
      children: [
        _OverviewCard(
          icon: Icons.person_add_alt_1_rounded,
          title: 'New Requests',
          value: newRequests,
          helper: newRequests == 0 ? 'No new request' : 'Review latest first',
          color: RestaurantDashboardPage.purple,
        ),
        _OverviewCard(
          icon: Icons.payments_rounded,
          title: 'Cash Pending',
          value: cashPending,
          helper: cashPending == 0 ? 'No COD pending' : 'Open cash details',
          color: RestaurantDashboardPage.orange,
        ),
        _OverviewCard(
          icon: Icons.verified_rounded,
          title: 'Online Verification',
          value: onlinePending,
          helper: onlinePending == 0 ? 'No online payment' : 'Verify payment',
          color: RestaurantDashboardPage.blue,
        ),
        _OverviewCard(
          icon: Icons.groups_rounded,
          title: 'Active Customers',
          value: activeCustomers,
          helper: activeCustomers == 0 ? 'No active plan' : 'Subscribed customers',
          color: RestaurantDashboardPage.green,
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.helper,
    required this.color,
  });

  final IconData icon;
  final String title;
  final int value;
  final String helper;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(.22)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withOpacity(.12),
            child: Icon(icon, color: color, size: 21),
          ),
          const Spacer(),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: RestaurantDashboardPage.muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 23, color: RestaurantDashboardPage.text)),
          const SizedBox(height: 2),
          Text(helper, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11)),
        ],
      ),
    );
  }
}

class _CashCollectionSection extends StatelessWidget {
  const _CashCollectionSection({
    required this.restaurant,
    required this.requests,
  });

  final RestaurantModel restaurant;
  final List<_RequestRecord> requests;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) return const SizedBox.shrink();

    return _SectionCard(
      icon: Icons.payments_rounded,
      title: 'Cash Collection Pending',
      subtitle: 'COD customers waiting for delivery and cash collection workflow.',
      accentColor: RestaurantDashboardPage.orange,
      child: Column(
        children: [
          for (final request in requests.take(8))
            _CustomerActionCard(
              request: request,
              badge: 'Awaiting Cash',
              badgeColor: RestaurantDashboardPage.orange,
              primaryLabel: 'Cash Details',
              primaryIcon: Icons.receipt_long_rounded,
              onPrimaryTap: () => _openCashDetails(context, restaurant, request),
              secondaryLabel: 'View Details',
              onSecondaryTap: () => _openRequestDetails(context, restaurant, request),
            ),
          if (requests.length > 8) _MoreCount(count: requests.length - 8),
        ],
      ),
    );
  }
}

class _PendingRequestsSection extends StatelessWidget {
  const _PendingRequestsSection({
    required this.restaurant,
    required this.requests,
  });

  final RestaurantModel restaurant;
  final List<_RequestRecord> requests;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: Icons.assignment_rounded,
      title: 'Pending Subscription Requests',
      subtitle: requests.isEmpty ? 'No pending subscription requests.' : 'Review new subscription requests.',
      accentColor: RestaurantDashboardPage.purple,
      child: requests.isEmpty
          ? const _EmptyState(text: 'No pending subscription requests yet.')
          : Column(
              children: [
                for (final request in requests.take(8))
                  _CustomerActionCard(
                    request: request,
                    badge: 'New',
                    badgeColor: RestaurantDashboardPage.purple,
                    primaryLabel: 'Review',
                    primaryIcon: Icons.rate_review_rounded,
                    onPrimaryTap: () => _openRequestDetails(context, restaurant, request),
                    secondaryLabel: 'View Details',
                    onSecondaryTap: () => _openRequestDetails(context, restaurant, request),
                  ),
                if (requests.length > 8) _MoreCount(count: requests.length - 8),
              ],
            ),
    );
  }
}

class _OnlineVerificationSection extends StatelessWidget {
  const _OnlineVerificationSection({
    required this.restaurant,
    required this.requests,
  });

  final RestaurantModel restaurant;
  final List<_RequestRecord> requests;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) return const SizedBox.shrink();

    return _SectionCard(
      icon: Icons.verified_rounded,
      title: 'Online Payment Verification',
      subtitle: 'Verify UPI/bank payment details.',
      accentColor: RestaurantDashboardPage.blue,
      child: Column(
        children: [
          for (final request in requests.take(8))
            _CustomerActionCard(
              request: request,
              badge: 'Verify',
              badgeColor: RestaurantDashboardPage.blue,
              primaryLabel: 'Verify',
              primaryIcon: Icons.verified_rounded,
              onPrimaryTap: () => _openRequestDetails(context, restaurant, request),
              secondaryLabel: 'View Details',
              onSecondaryTap: () => _openRequestDetails(context, restaurant, request),
            ),
          if (requests.length > 8) _MoreCount(count: requests.length - 8),
        ],
      ),
    );
  }
}

class _ActiveCustomersSection extends StatelessWidget {
  const _ActiveCustomersSection({required this.requests});

  final List<_RequestRecord> requests;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: Icons.groups_rounded,
      title: 'Active Customers',
      subtitle: requests.isEmpty ? 'Plans will appear after payment and activation.' : 'Customers with active subscriptions.',
      accentColor: RestaurantDashboardPage.green,
      child: requests.isEmpty
          ? const _EmptyState(text: 'No active customers yet.')
          : Column(
              children: [
                for (final request in requests.take(8)) _CustomerRow(request: request),
                if (requests.length > 8) _MoreCount(count: requests.length - 8),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: RestaurantDashboardPage.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accentColor.withOpacity(.12),
                child: Icon(icon, color: accentColor, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RestaurantDashboardPage.muted, fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _CustomerActionCard extends StatelessWidget {
  const _CustomerActionCard({
    required this.request,
    required this.badge,
    required this.badgeColor,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimaryTap,
    required this.secondaryLabel,
    required this.onSecondaryTap,
  });

  final _RequestRecord request;
  final String badge;
  final Color badgeColor;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimaryTap;
  final String secondaryLabel;
  final VoidCallback onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    final initial = request.customerName.isNotEmpty ? request.customerName[0].toUpperCase() : 'C';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFDFF),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: RestaurantDashboardPage.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFF3E8FF),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: RestaurantDashboardPage.purple,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.planName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: RestaurantDashboardPage.muted, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      request.mealType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: RestaurantDashboardPage.muted, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '₹${request.amount}',
                style: const TextStyle(
                  color: RestaurantDashboardPage.orange,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(
                request.isCashMode ? Icons.payments_rounded : Icons.credit_card_rounded,
                size: 16,
                color: badgeColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  request.paymentLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(.10),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: onPrimaryTap,
                    icon: Icon(primaryIcon, size: 16),
                    label: Text(primaryLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: badgeColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: onSecondaryTap,
                    icon: const Icon(Icons.visibility_rounded, size: 16),
                    label: Text(secondaryLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: RestaurantDashboardPage.text,
                      side: const BorderSide(color: RestaurantDashboardPage.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({required this.request});

  final _RequestRecord request;

  @override
  Widget build(BuildContext context) {
    final initial = request.customerName.isNotEmpty ? request.customerName[0].toUpperCase() : 'C';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFDFF),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: RestaurantDashboardPage.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFE8F5E9),
            child: Text(initial, style: const TextStyle(color: RestaurantDashboardPage.green, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.customerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text('${request.planName} • ${request.mealType}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RestaurantDashboardPage.muted, fontWeight: FontWeight.w700, fontSize: 12)),
              ],
            ),
          ),
          const Text('Active', style: TextStyle(color: RestaurantDashboardPage.green, fontWeight: FontWeight.w900, fontSize: 12)),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionItem>[
      _QuickActionItem(Icons.assignment_rounded, 'Requests'),
      _QuickActionItem(Icons.delivery_dining_rounded, 'Deliveries'),
      _QuickActionItem(Icons.groups_rounded, 'Customers'),
      _QuickActionItem(Icons.menu_book_rounded, 'Menu & Plans'),
      _QuickActionItem(Icons.trending_up_rounded, 'Reports'),
      _QuickActionItem(Icons.storefront_rounded, 'Restaurant Profile'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          itemCount: actions.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.02,
          ),
          itemBuilder: (context, index) {
            final action = actions[index];

            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                if (action.title == 'Restaurant Profile') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RestaurantProfilePage(restaurant: restaurant)),
                  );
                  return;
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${action.title} module will be added next.')),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: RestaurantDashboardPage.border),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(.025), blurRadius: 14, offset: const Offset(0, 7))],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: const Color(0xFFF3E8FF),
                      child: Icon(action.icon, color: RestaurantDashboardPage.purple, size: 20),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      action.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem(this.icon, this.title);

  final IconData icon;
  final String title;
}

class _MoreCount extends StatelessWidget {
  const _MoreCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RestaurantDashboardPage.border),
      ),
      child: Text(
        '+$count more customers',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: RestaurantDashboardPage.muted,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RestaurantDashboardPage.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: RestaurantDashboardPage.muted,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFEDD5)),
      ),
      child: const Row(
        children: [
          Icon(Icons.tips_and_updates_rounded, color: RestaurantDashboardPage.orange),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'For COD plans, cash and OTP verification will be completed by the delivery app after delivery.',
              style: TextStyle(
                color: Color(0xFF9A3412),
                fontWeight: FontWeight.w800,
                fontSize: 12,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationRequiredView extends StatelessWidget {
  const _RegistrationRequiredView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RestaurantDashboardPage.bg,
      body: Center(
        child: _StateCard(
          icon: Icons.storefront_rounded,
          title: 'Restaurant Profile Required',
          message: 'Complete your restaurant registration to start receiving subscription requests.',
          buttonText: 'Start Registration',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RestaurantRegistrationPage()),
            );
          },
        ),
      ),
    );
  }
}

class _PendingApprovalView extends StatelessWidget {
  const _PendingApprovalView({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RestaurantDashboardPage.bg,
      body: Center(
        child: _StateCard(
          icon: Icons.pending_actions_rounded,
          title: 'Admin Approval Pending',
          message: 'Your restaurant profile is under review. Dashboard features will become available after approval.',
          buttonText: 'View Status',
          onTap: () {},
        ),
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 330,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: RestaurantDashboardPage.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 62, color: RestaurantDashboardPage.orange),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 9),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: RestaurantDashboardPage.muted, height: 1.4, fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: RestaurantDashboardPage.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(buttonText, style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}

void _openCashDetails(BuildContext context, RestaurantModel restaurant, _RequestRecord request) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CashPaymentDetailsPage(
        requestId: request.id,
        restaurantId: restaurant.id,
      ),
    ),
  );
}

void _openRequestDetails(BuildContext context, RestaurantModel restaurant, _RequestRecord request) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => RestaurantRequestDetailsPage(
        requestId: request.id,
        restaurantId: restaurant.id,
      ),
    ),
  );
}

class _RequestRecord {
  const _RequestRecord({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  String _s(List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return fallback;
  }

  int _i(List<String> keys) {
    for (final key in keys) {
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

  String get status => _s(['status', 'requestStatus'], fallback: 'request_pending').toLowerCase();

  String get paymentStatus => _s(['paymentStatus'], fallback: '').toLowerCase();

  String get customerName => _s(['customerName', 'userName', 'name'], fallback: 'Customer');

  String get planName => _s(['planName', 'plan'], fallback: 'Plan');

  String get mealType => _s(['mealType'], fallback: 'Meal');

  int get amount => _i(['amount', 'totalAmount', 'total', 'payableAmount', 'selectedAmount', 'planAmount', 'price']);

  String get paymentMode => _s(['paymentMode', 'selectedPaymentMode'], fallback: '').toLowerCase();

  bool get isCashMode {
    final mode = paymentMode.replaceAll(' ', '_');
    return mode.contains('cash') || mode.contains('cod') || mode.contains('cash_on_delivery');
  }

  String get paymentLabel => isCashMode ? 'Cash on Delivery' : 'Online Payment';

  bool get isCancelled => status == 'cancelled_by_customer' || paymentStatus == 'cancelled';

  bool get isNewRequest => status == 'request_pending' || status == 'pending' || status == 'waiting_for_restaurant';

  bool get isApprovedPaymentPending => status == 'restaurant_approved_payment_pending' || status == 'payment_pending';

  bool get isCashCollectionPending {
    return isCashMode &&
        (isApprovedPaymentPending ||
            paymentStatus == 'cash_pending' ||
            paymentStatus == 'cash_collection_pending' ||
            paymentStatus == 'cash_to_be_collected' ||
            paymentStatus == 'cod_pending' ||
            paymentStatus == 'cash_on_delivery');
  }

  bool get isOnlineVerificationPending {
    return !isCashMode &&
        (status == 'customer_payment_submitted' ||
            status == 'restaurant_payment_verification_required' ||
            paymentStatus == 'submitted' ||
            paymentStatus == 'verification_pending');
  }

  bool get isActivePlan {
    final cashOtpVerified = data['cashOtpVerified'] == true || data['cashVerified'] == true;
    if (isCashMode) {
      return status == 'payment_verified_plan_active' && cashOtpVerified;
    }
    return status == 'payment_verified_plan_active' || status == 'plan_active';
  }

  DateTime get createdAt {
    final value = data['createdAt'] ?? data['requestedAt'] ?? data['updatedAt'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
