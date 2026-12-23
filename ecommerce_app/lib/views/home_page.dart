import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../services/product_service.dart';
import '../configs/app_preference.dart';
import 'all_products_page.dart';
import 'detail_page.dart';
import 'login_page.dart';
import 'notification_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final productService = ProductService();
  List<Product> products = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    getData();
  }

  Future<void> getData() async {
    try {
      products = await productService.getAllProducts();
    } catch (_) {
      // Handled
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  final List<Map<String, dynamic>> listCategory = const [
    {
      'name': 'Sneakers',
      'icon': Icons.directions_run,
    },
    {
      'name': 'Watches',
      'icon': Icons.watch,
    },
    {
      'name': 'Streetwear',
      'icon': Icons.checkroom,
    },
    {
      'name': 'Hoodies',
      'icon': Icons.dry_cleaning,
    },
    {
      'name': 'All',
      'icon': Icons.grid_view,
    },
  ];

  Widget buildBanner() {
    return Container(
      margin: const EdgeInsets.all(15),
      height: 220,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF141414), Color(0xFF2C1215)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -6,
            bottom: 8,
            top: 8,
            width: 195,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Image.asset(
                'assets/images/p1.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: Colors.red,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 190, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'STUDIO COLLECTION',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'អាណាចក្រ ស្ទាយ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'ANAJAK STYLE',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Authentic Sneakers, Watches & Streetwear • ABA KHQR Ready',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTitle(String title) {
    return Row(
      children: [
        const SizedBox(width: 15),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        InkWell(
          onTap: () {
            Navigator.pushNamed(context, AllProductsPage.routeName);
          },
          child: const Text(
            'See All',
            style: TextStyle(fontSize: 16, color: Colors.red),
          ),
        ),
        const SizedBox(width: 15),
      ],
    );
  }

  Widget buildListCategory() {
    return Container(
      margin: const EdgeInsets.only(left: 10),
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: listCategory.length,
        itemBuilder: (context, index) {
          final category = listCategory[index];
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              Navigator.pushNamed(
                context,
                AllProductsPage.routeName,
                arguments: category['name'],
              );
            },
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(5),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade400,
                        blurRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    category['icon'] as IconData,
                    size: 40,
                    color: Colors.red.shade700,
                  ),
                ),
                Text('${category['name']}'),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget buildListProduct(List<Product> data) {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        itemBuilder: (context, index) => productItem(context, data[index]),
      ),
    );
  }

  Widget productItem(BuildContext context, Product product) {
    bool isFav = false;
    CartProvider? cart;
    try {
      cart = context.watch<CartProvider>();
      isFav = cart.isFavorite(product.id);
    } catch (_) {}

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          DetailPage.routeName,
          arguments: product,
        );
      },
      child: Container(
        clipBehavior: Clip.hardEdge,
        margin: const EdgeInsets.all(5),
        width: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade300,
              blurRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                CartProvider.buildProductImage(
                  product,
                  height: 130,
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: InkWell(
                    onTap: () {
                      try {
                        context.read<CartProvider>().toggleFavorite(product.id);
                      } catch (_) {}
                    },
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      radius: 18,
                      child: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? Colors.red : Colors.grey,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    product.category.name,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '\$ ${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          try {
                            context.read<CartProvider>().addItem(product);
                            CartProvider.showAddedToast(
                              context,
                              'Added ${product.title} to cart',
                            );
                          } catch (_) {}
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.red,
                          ),
                          child: const Icon(
                            Icons.shopping_cart_checkout_sharp,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'អាណាចក្រ ស្ទាយ — ANAJAK STYLE',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'E-Shop',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              final String? token = AppPreference.getToken();
              if (token == null) {
                Navigator.pushNamed(context, LoginPage.routeName);
              } else {
                Navigator.pushNamed(context, NotificationPage.routeName);
              }
            },
            icon: const Icon(Icons.notifications_active),
          ),
          const SizedBox(width: 15),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              children: [
                buildBanner(),
                buildTitle('Categories'),
                const SizedBox(height: 10),
                buildListCategory(),
                const SizedBox(height: 10),
                buildTitle('Popular Product'),
                const SizedBox(height: 10),
                buildListProduct(products),
                const SizedBox(height: 10),
                buildTitle('New Product'),
                const SizedBox(height: 10),
                buildListProduct(products),
              ],
            ),
    );
  }
}
