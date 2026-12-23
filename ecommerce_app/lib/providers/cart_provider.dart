import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:khqr_sdk/khqr_sdk.dart';
import '../configs/api_config.dart';
import '../models/product.dart';

class CartItem {
  final Product product;
  final String size;
  final String color;
  int quantity;

  CartItem({
    required this.product,
    required this.size,
    required this.color,
    this.quantity = 1,
  });

  double get itemTotal => product.price * quantity;
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  final Set<int> _favoriteIds = {};
  List<Map<String, dynamic>> _orders = [];
  String _deliveryAddress = 'St. 2004, Sen Sok, Phnom Penh';
  String _deliveryPhone = '012 345 678';

  List<CartItem> get items => List.unmodifiable(_items);
  Set<int> get favoriteIds => _favoriteIds;
  List<Map<String, dynamic>> get orders => List.unmodifiable(_orders);
  String get deliveryAddress => _deliveryAddress;
  String get deliveryPhone => _deliveryPhone;

  void updateDeliveryInfo({required String address, required String phone}) {
    if (address.trim().isNotEmpty) _deliveryAddress = address.trim();
    if (phone.trim().isNotEmpty) _deliveryPhone = phone.trim();
    notifyListeners();
  }

  int get totalQuantity => _items.fold(0, (sum, item) => sum + item.quantity);
  double get totalPrice => _items.fold(0.0, (sum, item) => sum + item.itemTotal);

  bool isFavorite(int productId) => _favoriteIds.contains(productId);

  void toggleFavorite(int productId) {
    if (_favoriteIds.contains(productId)) {
      _favoriteIds.remove(productId);
    } else {
      _favoriteIds.add(productId);
    }
    notifyListeners();
  }

  void addItem(
    Product product, {
    String? size,
    String? color,
    int quantity = 1,
  }) {
    final chosenSize = size ?? (product.sizes.isNotEmpty ? product.sizes.first : 'M');
    final chosenColor = color ?? (product.colors.isNotEmpty ? product.colors.first : 'Black');

    final index = _items.indexWhere(
      (item) =>
          item.product.id == product.id &&
          item.size == chosenSize &&
          item.color == chosenColor,
    );

    if (index >= 0) {
      _items[index].quantity += quantity;
    } else {
      _items.add(
        CartItem(
          product: product,
          size: chosenSize,
          color: chosenColor,
          quantity: quantity,
        ),
      );
    }
    notifyListeners();
  }

  void incrementQuantity(int index) {
    if (index >= 0 && index < _items.length) {
      _items[index].quantity += 1;
      notifyListeners();
    }
  }

  void decrementQuantity(int index) {
    if (index >= 0 && index < _items.length) {
      if (_items[index].quantity > 1) {
        _items[index].quantity -= 1;
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
    }
  }

  void removeItem(int index) {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  Future<Map<String, dynamic>> createOrderAndKhqr({
    String? address,
    String? phone,
  }) async {
    final txId = 'QR_${DateTime.now().millisecondsSinceEpoch ~/ 1000}';
    final shippingAddress =
        (address != null && address.trim().isNotEmpty) ? address.trim() : _deliveryAddress;
    final contactPhone =
        (phone != null && phone.trim().isNotEmpty) ? phone.trim() : _deliveryPhone;
    _deliveryAddress = shippingAddress;
    _deliveryPhone = contactPhone;
    final amount = totalPrice;

    Map<String, dynamic>? backendOrder;

    try {
      final url = ApiConfig.uri(ApiConfig.orders);
      final body = jsonEncode({
        'amount': amount,
        'remark': 'Order $txId',
        'address': shippingAddress,
        'phone': contactPhone,
        'items': _items.map((e) => {
              'product_id': e.product.id,
              'title': e.product.title,
              'price': e.product.price,
              'size': e.size,
              'color': e.color,
              'quantity': e.quantity,
            }).toList(),
      });

      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = jsonDecode(resp.body);
        if (data is Map && data['order'] is Map) {
          backendOrder = Map<String, dynamic>.from(data['order']);
        }
      }
    } catch (_) {
      // Backend offline or running in mock/widget test
    }

    // Verify or generate valid EMVCo Bakong KHQR
    String qrString = backendOrder?['qr']?.toString() ?? '';
    final isQrValid = qrString.isNotEmpty && KhqrSdk.verify(qrString).isValid;

    if (!isQrValid) {
      final merchantInfo = MerchantInfo(
        bakongAccountId: 'anajakstyle@aba',
        merchantName: 'ANAJAK STYLE',
        acquiringBank: 'ABA Bank',
        merchantId: '123456',
        currency: KhqrCurrency.usd,
        amount: amount,
        merchantCity: 'Phnom Penh',
        billNumber: txId,
        expirationTimestamp:
            DateTime.now().add(const Duration(minutes: 5)).millisecondsSinceEpoch,
      );
      final gen = KhqrSdk.generateMerchant(merchantInfo);
      qrString = gen.data?.qr ?? '';
    }

    final order = <String, dynamic>{
      'transaction_id': backendOrder?['transaction_id'] ?? txId,
      'amount': amount,
      'total_amount': backendOrder?['total_amount'] ?? amount,
      'status': backendOrder?['status'] ?? 'PENDING',
      'date': backendOrder?['date'] ?? 'Just now',
      'qr': qrString,
      'qr_url': backendOrder?['qr_url'],
      'checkout_url': backendOrder?['checkout_url'],
      'md5': backendOrder?['md5'] ?? '',
      'address': shippingAddress,
      'phone': contactPhone,
      'receiver_name': backendOrder?['merchant_name'] ?? 'ANAJAK STYLE',
      'delivery_step': (backendOrder?['status'] == 'PAID') ? 2 : 0,
      'items': backendOrder?['items'] ??
          _items
              .map((e) => {
                    'product_id': e.product.id,
                    'title': e.product.title,
                    'price': e.product.price,
                    'size': e.size,
                    'color': e.color,
                    'quantity': e.quantity,
                  })
              .toList(),
    };

    if (backendOrder == null) {
      _orders = [order, ..._orders];
    }

    return order;
  }

  // ponytail: one shared studio image renderer across all 5 product views
  static Widget buildProductImage(
    Product product, {
    required double height,
    double width = double.infinity,
    double padding = 8.0,
  }) {
    final isStudioAsset = product.image.contains('/images/p') ||
        product.image.startsWith('assets/');

    if (isStudioAsset && product.id >= 1 && product.id <= 10) {
      return Container(
        height: height,
        width: width,
        color: Colors.transparent,
        padding: EdgeInsets.all(padding),
        child: Image.asset(
          'assets/images/p${product.id}.png',
          height: height,
          width: width,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Image.network(
            product.image,
            height: height,
            width: width,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(Icons.image_outlined, size: 40, color: Colors.grey),
            ),
          ),
        ),
      );
    }

    return Image.network(
      product.image,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        height: height,
        width: width,
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_outlined,
          size: 40,
          color: Colors.grey,
        ),
      ),
    );
  }

  static const List<Map<String, String>> deliveryStages = [
    {
      'title': 'Order Placed',
      'subtitle': 'Order registered with អាណាចក្រ ស្ទាយ — ANAJAK STYLE',
    },
    {
      'title': 'ABA KHQR Payment Confirmed',
      'subtitle': 'Instant verification via Bakong / AnajakPay Gateway',
    },
    {
      'title': 'Packed at Warehouse',
      'subtitle': 'Quality inspected & packaged at Sen Sok Hub',
    },
    {
      'title': 'Out for Delivery in Phnom Penh',
      'subtitle': 'Courier: Anajak Express Rider (012 888 999) en route',
    },
    {
      'title': 'Delivered',
      'subtitle': 'Package handed over at shipping address',
    },
  ];

  static int resolveDeliveryStep(Map<String, dynamic> order) {
    final explicit = order['delivery_step'];
    if (explicit is int) return explicit.clamp(0, deliveryStages.length - 1);
    return order['status'] == 'PAID' ? 2 : 0;
  }

  static String deliveryStageLabel(Map<String, dynamic> order) {
    final step = resolveDeliveryStep(order);
    return deliveryStages[step]['title']!;
  }

  void advanceDeliveryStep(String transactionId) {
    for (final order in _orders) {
      if (order['transaction_id'] == transactionId) {
        final current = resolveDeliveryStep(order);
        if (current < deliveryStages.length - 1) {
          order['delivery_step'] = current + 1;
          if (current + 1 >= 1) {
            order['status'] = 'PAID';
          }
        }
      }
    }
    notifyListeners();
  }

  // ponytail: one shared bottom-sheet helper for order delivery tracking across Cart & Profile
  static Future<void> showOrderTrackingSheet(
    BuildContext context,
    Map<String, dynamic> order, {
    CartProvider? cart,
  }) async {
    final txId = order['transaction_id']?.toString() ?? 'QR_ORDER';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final currentStep = resolveDeliveryStep(order);
            final address =
                order['address']?.toString() ?? 'St. 2004, Sen Sok, Phnom Penh';
            final phone = order['phone']?.toString() ?? '012 345 678';

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Order Delivery Tracking',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Order ID: $txId',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade100),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_shipping_outlined,
                              color: Colors.red,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Delivering to: $address',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Contact: $phone • Est. 45–60 mins',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...List.generate(deliveryStages.length, (index) {
                        final stage = deliveryStages[index];
                        final isDone = index <= currentStep;
                        final isCurrent = index == currentStep;
                        final isLast = index == deliveryStages.length - 1;

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDone
                                        ? Colors.green
                                        : Colors.grey.shade300,
                                  ),
                                  child: Icon(
                                    isDone ? Icons.check : Icons.circle,
                                    size: isDone ? 16 : 8,
                                    color: Colors.white,
                                  ),
                                ),
                                if (!isLast)
                                  Container(
                                    width: 2,
                                    height: 28,
                                    color: index < currentStep
                                        ? Colors.green
                                        : Colors.grey.shade300,
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stage['title']!,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isCurrent
                                            ? Colors.green.shade800
                                            : (isDone
                                                ? Colors.black87
                                                : Colors.grey),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      stage['subtitle']!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDone
                                            ? Colors.grey.shade700
                                            : Colors.grey.shade400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                      if (currentStep < deliveryStages.length - 1) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final next = currentStep + 1;
                              order['delivery_step'] = next;
                              order['status'] = 'PAID';
                              cart?.advanceDeliveryStep(txId);
                              setSheetState(() {});
                            },
                            icon: const Icon(
                              Icons.fast_forward,
                              size: 18,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Simulate Next Delivery Step (Demo)',
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ponytail: one shared helper replaces 4 duplicated SnackBar blocks
  static void showAddedToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.black87,
          margin: const EdgeInsets.only(bottom: 72, left: 72, right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(milliseconds: 1300),
        ),
      );
  }

  Future<bool> checkPaymentStatus(String transactionId) async {
    try {
      final url = ApiConfig.uri('${ApiConfig.checkPayment}/$transactionId');
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is Map && data['status'] == 'PAID') {
          clearCart();
          await fetchOrders();
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<bool> confirmPayment(String transactionId) async {
    try {
      final url = ApiConfig.uri(ApiConfig.confirmPayment);
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'transaction_id': transactionId}),
      );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is Map && data['status'] == 'PAID') {
          clearCart();
          await fetchOrders();
          return true;
        }
      }
    } catch (_) {}

    // Fallback confirmation for offline/demo simulation
    for (final order in _orders) {
      if (order['transaction_id'] == transactionId) {
        order['status'] = 'PAID';
      }
    }
    clearCart();
    notifyListeners();
    return true;
  }

  Future<void> fetchOrders() async {
    try {
      final url = ApiConfig.uri(ApiConfig.orders);
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List) {
          _orders = data.map((e) => Map<String, dynamic>.from(e)).toList();
          notifyListeners();
        }
      }
    } catch (_) {}
  }
}
