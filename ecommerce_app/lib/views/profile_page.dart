import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../configs/app_preference.dart';
import '../providers/cart_provider.dart';
import '../services/auth_service.dart';
import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final authService = AuthService();
  bool isLoggedIn = false;
  Map<String, dynamic>? profile;

  @override
  void initState() {
    super.initState();
    checkAuth();
  }

  Future<void> checkAuth() async {
    final token = AppPreference.getToken();
    final logged = token != null && token.isNotEmpty;
    if (logged) {
      try {
        profile = await authService.getProfile();
        if (mounted) {
          context.read<CartProvider>().fetchOrders();
        }
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        isLoggedIn = logged;
      });
    }
  }

  Future<void> _logout() async {
    await authService.logout();
    if (mounted) {
      setState(() {
        isLoggedIn = false;
        profile = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logged out successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> orders = [];
    try {
      orders = context.watch<CartProvider>().orders;
    } catch (_) {}

    return Scaffold(
      appBar: AppBar(
        title: const Center(
          child: Text(
            'Profile',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
      body: !isLoggedIn
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: Colors.grey.shade200,
                      child: const Icon(
                        Icons.person_outline,
                        size: 48,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'អាណាចក្រ ស្ទាយ — ANAJAK STYLE',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Login to view your saved addresses and order history.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: const Text(
                        'Demo Credentials: minea / 123456',
                        style: TextStyle(color: Colors.black87, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 200,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.pushNamed(context, LoginPage.routeName);
                          checkAuth();
                        },
                        icon: const Icon(Icons.login, color: Colors.white),
                        label: const Text('Login', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 200,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.pushNamed(
                            context,
                            LoginPage.routeName,
                            arguments: 'signup',
                          );
                          checkAuth();
                        },
                        icon: const Icon(Icons.person_add_alt_1_outlined, color: Colors.red),
                        label: const Text(
                          'Sign Up',
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // User Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade200,
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.red.shade100,
                        child: Text(
                          (profile?['name'] ?? 'Dy Minea').substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?['name'] ?? 'Dy Minea',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@${profile?['username'] ?? 'minea'}',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile?['phone'] ?? '012 345 678',
                              style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        tooltip: 'Logout',
                        onPressed: _logout,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Shipping Address Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade200,
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.location_on_outlined, color: Colors.red),
                          SizedBox(width: 8),
                          Text(
                            'Shipping Address',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Text(
                        profile?['address'] ?? 'St. 2004, Sen Sok, Phnom Penh, Cambodia',
                        style: TextStyle(color: Colors.grey.shade800, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Order History Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Order History',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${orders.length} orders',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Orders List
                if (orders.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: const Text(
                      'No past orders found',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  ...orders.map((order) {
                    final isPaid = order['status'] == 'PAID';
                    final txId = order['transaction_id']?.toString() ?? 'QR_...';
                    final date = order['date']?.toString() ?? '';
                    final amount = (order['total_amount'] as num?)?.toDouble() ??
                        (order['amount'] as num?)?.toDouble() ??
                        0.0;
                    final rawItems = (order['items'] as List?) ?? const [];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  txId,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isPaid ? Colors.green.shade50 : Colors.amber.shade50,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isPaid ? Colors.green.shade300 : Colors.amber.shade300,
                                    ),
                                  ),
                                  child: Text(
                                    isPaid ? 'PAID' : 'PENDING',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isPaid ? Colors.green.shade800 : Colors.amber.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (date.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                date,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                            if (rawItems.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              ...rawItems.map((item) {
                                if (item is! Map) return const SizedBox.shrink();
                                final qty = item['quantity'] ?? 1;
                                final title = item['title'] ?? 'Item';
                                final size = item['size'] ?? '';
                                final color = item['color'] ?? '';
                                final variant = [size, color]
                                    .where((s) => s.toString().isNotEmpty)
                                    .join(' • ');
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '${qty}x $title${variant.isNotEmpty ? ' ($variant)' : ''}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black87,
                                    ),
                                  ),
                                );
                              }),
                            ],
                            const Divider(height: 16),
                            Row(
                              children: [
                                const Icon(
                                  Icons.local_shipping_outlined,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${CartProvider.deliveryStageLabel(order)} • ${order['address'] ?? 'St. 2004, Sen Sok, Phnom Penh'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Amount:',
                                  style: TextStyle(color: Colors.grey),
                                ),
                                Text(
                                  '\$ ${amount.toStringAsFixed(2)} USD',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () {
                                    CartProvider.showOrderTrackingSheet(
                                      context,
                                      order,
                                      cart: context.read<CartProvider>(),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.map_outlined,
                                    size: 16,
                                    color: Colors.black87,
                                  ),
                                  label: const Text(
                                    'Track Delivery',
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (!isPaid) ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () async {
                                      await context.read<CartProvider>().confirmPayment(txId);
                                      if (context.mounted) {
                                        CartProvider.showAddedToast(
                                          context,
                                          'Payment completed for $txId',
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.check_circle_outline, size: 16, color: Colors.red),
                                    label: const Text(
                                      'Complete Payment',
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
