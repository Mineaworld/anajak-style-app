import 'dart:async';
import 'package:flutter/material.dart';
import 'package:khqr_sdk/khqr_sdk.dart';
import 'package:provider/provider.dart';
import 'package:qr/qr.dart';
import '../configs/app_preference.dart';
import '../providers/cart_provider.dart';
import '../services/auth_service.dart';
import 'login_page.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool isCreatingOrder = false;

  int _resolveQrTypeNumber(String qr) {
    if (qr.isEmpty) return 10;
    try {
      return QrCode.fromData(
        data: qr,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      ).typeNumber;
    } catch (_) {
      return 14;
    }
  }

  Future<void> _showKhqrModal(Map<String, dynamic> order) async {
    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (modalContext) {
        return _KhqrPaymentModal(
          order: order,
          qrTypeNumber: _resolveQrTypeNumber(order['qr']?.toString() ?? ''),
        );
      },
    );

    if (paid == true && mounted) {
      order['status'] = 'PAID';
      order['delivery_step'] = 2;
      _showSuccessDialog(order);
    }
  }

  Future<bool> _ensureLoggedIn(CartProvider cart) async {
    final token = AppPreference.getToken();
    if (token != null && token.isNotEmpty) return true;

    CartProvider.showAddedToast(
      context,
      'Please login before checkout to confirm your shipping address',
    );

    final loggedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        settings: const RouteSettings(
          name: LoginPage.routeName,
          arguments: 'return_to_caller',
        ),
        builder: (_) => const LoginPage(),
      ),
    );

    final newToken = AppPreference.getToken();
    if (loggedIn == true || (newToken != null && newToken.isNotEmpty)) {
      try {
        final profile = await AuthService().getProfile();
        if (profile != null) {
          cart.updateDeliveryInfo(
            address: profile['address']?.toString() ?? cart.deliveryAddress,
            phone: profile['phone']?.toString() ?? cart.deliveryPhone,
          );
        }
      } catch (_) {}
      if (mounted) setState(() {});
      return true;
    }
    return false;
  }

  Future<void> _editDeliveryDialog(CartProvider cart) async {
    final addrCtrl = TextEditingController(text: cart.deliveryAddress);
    final phoneCtrl = TextEditingController(text: cart.deliveryPhone);

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delivery Address & Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: addrCtrl,
              decoration: const InputDecoration(
                labelText: 'Shipping Address',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(
                labelText: 'Contact Phone',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              cart.updateDeliveryInfo(
                address: addrCtrl.text,
                phone: phoneCtrl.text,
              );
              Navigator.of(dialogCtx).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(Map<String, dynamic> order) {
    CartProvider? cart;
    try {
      cart = context.read<CartProvider>();
    } catch (_) {}

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 8),
            Expanded(child: Text('Payment Successful!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your order has been paid and is being packed for delivery.',
              style: TextStyle(color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Text(
              'Transaction ID: ${order['transaction_id']}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Amount: \$ ${(order['amount'] as num?)?.toDouble().toStringAsFixed(2) ?? '0.00'} USD',
              style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Delivering to: ${order['address'] ?? 'St. 2004, Sen Sok, Phnom Penh'}',
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
            const SizedBox(height: 2),
            Text(
              'Est. Delivery: 45–60 mins (Phnom Penh Express)',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
        actions: [
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              CartProvider.showOrderTrackingSheet(
                context,
                order,
                cart: cart,
              );
            },
            icon: const Icon(Icons.local_shipping_outlined, size: 18, color: Colors.red),
            label: const Text('Track Order', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Done', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    CartProvider? cart;
    try {
      cart = context.watch<CartProvider>();
    } catch (_) {}

    final items = cart?.items ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Cart',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: Colors.grey),
              tooltip: 'Clear Cart',
              onPressed: () {
                cart?.clearCart();
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 72,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Cart',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Your cart is currently empty',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.shade200,
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CartProvider.buildProductImage(
                                item.product,
                                width: 70,
                                height: 70,
                                padding: 4,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade200,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Size: ${item.size}',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade200,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          item.color,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '\$ ${item.product.price.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                                  onPressed: () {
                                    cart?.removeItem(index);
                                  },
                                ),
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () => cart?.decrementQuantity(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.grey.shade300),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Icon(Icons.remove, size: 14),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                      child: Text(
                                        '${item.quantity}',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => cart?.incrementQuantity(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.grey.shade300),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Icon(Icons.add, size: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Checkout Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(20),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Shipping Address & Contact bar
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_outlined, color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cart?.deliveryAddress ?? 'St. 2004, Sen Sok, Phnom Penh',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      'Phone: ${cart?.deliveryPhone ?? '012 345 678'}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (cart != null)
                                TextButton(
                                  onPressed: () => _editDeliveryDialog(cart!),
                                  child: const Text(
                                    'Edit',
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Subtotal', style: TextStyle(color: Colors.grey)),
                            Text(
                              '\$ ${cart?.totalPrice.toStringAsFixed(2) ?? '0.00'}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Delivery', style: TextStyle(color: Colors.grey)),
                            Text(
                              'Free',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total USD',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '\$ ${cart?.totalPrice.toStringAsFixed(2) ?? '0.00'}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isCreatingOrder
                                ? null
                                : () async {
                                    if (cart == null || cart.items.isEmpty) return;
                                    final authed = await _ensureLoggedIn(cart);
                                    if (!authed || !mounted) return;
                                    setState(() => isCreatingOrder = true);
                                    try {
                                      final order = await cart.createOrderAndKhqr(
                                        address: cart.deliveryAddress,
                                        phone: cart.deliveryPhone,
                                      );
                                      if (mounted) {
                                        await _showKhqrModal(order);
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => isCreatingOrder = false);
                                      }
                                    }
                                  },
                            icon: isCreatingOrder
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.qr_code_2, color: Colors.white),
                            label: Text(
                              isCreatingOrder ? 'Generating KHQR...' : 'Pay with ABA KHQR',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade700,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _KhqrPaymentModal extends StatefulWidget {
  final Map<String, dynamic> order;
  final int qrTypeNumber;
  const _KhqrPaymentModal({
    required this.order,
    this.qrTypeNumber = 12,
  });

  @override
  State<_KhqrPaymentModal> createState() => _KhqrPaymentModalState();
}

class _KhqrPaymentModalState extends State<_KhqrPaymentModal> {
  Timer? _pollingTimer;
  Timer? _countdownTimer;
  int remainingSeconds = 180;
  bool isProcessing = false;

  @override
  void initState() {
    super.initState();
    startPolling();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (remainingSeconds > 0) {
        setState(() => remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  void startPolling() {
    final txId = widget.order['transaction_id']?.toString() ?? '';
    if (txId.isEmpty) return;

    // Poll every 3 seconds respecting AnajakPay rate limits
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      try {
        final paid = await context.read<CartProvider>().checkPaymentStatus(txId);
        if (paid && mounted) {
          timer.cancel();
          _countdownTimer?.cancel();
          Navigator.of(context).pop(true);
        }
      } catch (_) {}
    });
  }

  Future<void> _simulatePayment() async {
    final txId = widget.order['transaction_id']?.toString() ?? '';
    setState(() => isProcessing = true);
    _pollingTimer?.cancel();
    _countdownTimer?.cancel();

    try {
      final success = await context.read<CartProvider>().confirmPayment(txId);
      if (mounted) {
        setState(() => isProcessing = false);
        if (success) {
          Navigator.of(context).pop(true);
        }
      }
    } catch (_) {
      if (mounted) setState(() => isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = (widget.order['amount'] as num?)?.toDouble() ?? 0.0;
    final qrString = widget.order['qr']?.toString() ?? '';
    final receiver = widget.order['receiver_name']?.toString() ?? 'ANAJAK STYLE';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag notch
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'ABA Pay (KHQR)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Official NBC KHQR Card Widget from khqr_sdk
              KhqrCardWidget(
                width: 300.0,
                receiverName: receiver,
                amount: amount,
                currency: KhqrCurrency.usd,
                qr: qrString.isNotEmpty ? qrString : 'No Content',
                qrTypeNumber: widget.qrTypeNumber,
                keepIntegerDecimal: false,
                showCurrencySymbol: false,
                alwaysShowBakongIcon: true,
              ),

              const SizedBox(height: 12),

              // Countdown timer display
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.timer_outlined, size: 16, color: Colors.red),
                  const SizedBox(width: 6),
                  Text(
                    'Expires in ${remainingSeconds ~/ 60}:${(remainingSeconds % 60).toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Waiting for payment (checking every 3s)...',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 1-Click Demo confirmation button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isProcessing ? null : _simulatePayment,
                  icon: isProcessing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: const Text(
                    'Simulate Scan & Pay (Demo)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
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
      ),
    );
  }
}
