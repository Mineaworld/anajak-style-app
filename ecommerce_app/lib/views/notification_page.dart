import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';

class NotificationPage extends StatefulWidget {
  static const routeName = '/notification';
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        context.read<CartProvider>().fetchOrders();
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    // ponytail: reuse CartProvider.orders directly instead of adding a NotificationService
    List<Map<String, dynamic>> orders = [];
    try {
      orders = context.watch<CartProvider>().orders;
    } catch (_) {}

    final promos = <Map<String, String>>[
      {
        'title': 'Live ABA KHQR Test Ready (\$0.01)',
        'body':
            'Nike Air Jordan 1 Low OG & Adidas Samba OG are set to \$0.01 for real ABA Mobile scan testing.',
        'time': 'Pinned',
      },
      {
        'title': 'Free Phnom Penh Express Delivery',
        'body':
            'All អាណាចក្រ ស្ទាយ (ANAJAK STYLE) orders include complimentary same-day delivery across Phnom Penh.',
        'time': 'Today',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notification',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...orders.map((order) {
            final isPaid = order['status'] == 'PAID';
            final txId = order['transaction_id'] ?? 'QR_ORDER';
            final amount = (order['total_amount'] as num?)?.toDouble() ??
                (order['amount'] as num?)?.toDouble() ??
                0.0;
            final date = order['date']?.toString() ?? 'Recent';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      isPaid ? Colors.green.shade50 : Colors.amber.shade50,
                  child: Icon(
                    isPaid ? Icons.verified : Icons.qr_code_2,
                    color: isPaid ? Colors.green : Colors.amber.shade800,
                  ),
                ),
                title: Text(
                  isPaid
                      ? 'Payment Confirmed — $txId'
                      : 'Awaiting ABA KHQR Payment — $txId',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Total: \$ ${amount.toStringAsFixed(2)} USD • $date',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ),
              ),
            );
          }),
          ...promos.map((promo) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.red.shade50,
                  child: const Icon(
                    Icons.local_offer_outlined,
                    color: Colors.red,
                  ),
                ),
                title: Text(
                  promo['title']!,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    promo['body']!,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ),
                trailing: Text(
                  promo['time']!,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
