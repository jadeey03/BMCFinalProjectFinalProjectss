import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/screens/admin_panel_screen.dart';
import 'package:ecommerce_app/widgets/product_card.dart';
import 'package:ecommerce_app/screens/product_detail_screen.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/cart_screen.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_app/screens/order_history_screen.dart';
import 'package:ecommerce_app/screens/profile_screen.dart';
import 'package:ecommerce_app/widgets/notification_icon.dart';
import 'package:ecommerce_app/screens/chat_screen.dart';
// Note: order_history_screen was imported twice, removed one.


// Color constants for better look
const Color kPrimaryColor = Color(0xFF00897B); // Teal
const Color kAccentColor = Color(0xFFFFB300); // Amber

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  String _userRole = 'user';

  // State for search query and category filtering
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Gucci',
    'Hermès',
    'Louis Vuitton'
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    if (_currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        setState(() {
          _userRole = doc.data()!['role'];
        });
      }
    } catch (e) {
      print("Error fetching user role: $e");
    }
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  Stream<QuerySnapshot> _productStream() {
    Query query = _firestore.collection('products');

    // 1. Category Filtering
    if (_selectedCategory != 'All') {
      query = query.where('category', isEqualTo: _selectedCategory);
    }

    // Default ordering (Requires composite index if combined with category filter)
    query = query.orderBy('createdAt', descending: true);

    return query.snapshots();
  }

  Future<List<DocumentSnapshot>> _fetchPopularItems() async {
    try {
      final snapshot = await _firestore
          .collection('products')
      // Requires a single-field index on 'salesCount' descending
          .orderBy('salesCount', descending: true)
          .limit(10) // Show top 10 popular items
          .get();
      return snapshot.docs;
    } catch (e) {
      print("Error fetching popular items: $e");
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.lightBlueAccent,
      appBar: AppBar(
        title: Image.asset(
          'assets/image/logo.png',
          height: 50,
          width: 300,
        ),
        actions: [
          Consumer<CartProvider>(
            builder: (context, cart, child) {
              return Badge(
                label: Text(cart.itemCount.toString()),
                isLabelVisible: cart.itemCount > 0,
                child: IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const CartScreen(),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const NotificationIcon(),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'My Orders',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const OrderHistoryScreen(),
                ),
              );
            },
          ),
          if (_userRole == 'admin')
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Admin Panel',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AdminPanelScreen(),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // 1. Search Bar
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverToBoxAdapter(
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search for products...',
                  prefixIcon: const Icon(Icons.search, color: kPrimaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 0, horizontal: 16),
                ),
              ),
            ),
          ),

          // 2. Categories List
          SliverToBoxAdapter(
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final isSelected = category == _selectedCategory;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      selectedColor: kPrimaryColor,
                      backgroundColor: Colors.grey.shade200,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : kPrimaryColor,
                        fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. Popular Items Section (Horizontal Scroll)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            ),
          ),
          SliverToBoxAdapter(
            child: FutureBuilder<List<DocumentSnapshot>>(
              future: _fetchPopularItems(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 250,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError ||
                    snapshot.data == null ||
                    snapshot.data!.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.only(left: 16.0),
                  );
                }

                final popularProducts = snapshot.data!;
                return SizedBox(
                  height: 250, // Fixed height for horizontal list
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: popularProducts.length,
                    itemBuilder: (context, index) {
                      final productDoc = popularProducts[index];
                      final productData =
                      productDoc.data() as Map<String, dynamic>;

                      // Conversion for price
                      final price =
                          (productData['price'] as num?)?.toDouble() ?? 0.0;

                      return Container(
                        width: 150,
                        margin: const EdgeInsets.only(right: 12),
                        child: ProductCard(
                          productName: (productData['name'] as String?) ??
                              'Unknown Product',
                          price: price,
                          imageUrl: (productData['imageUrl'] as String?) ?? '',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => ProductDetailScreen(
                                  productData: productData,
                                  productId: productDoc.id,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),

          // 4. Main Products Grid
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(10.0, 16.0, 10.0, 10.0),
            sliver: StreamBuilder<QuerySnapshot>(
              stream: _productStream(), // Now only filters by category
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()));
                }

                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                      child: Center(child: Text('Error: ${snapshot.error}')));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Text(
                          'No products found matching your filter.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }

                final products = snapshot.data!.docs;

                // --- Client-Side Search Filtering Logic ---
                final filteredProducts = products.where((productDoc) {
                  if (_searchQuery.isEmpty) {
                    return true; // Show all products if no search query
                  }

                  final productData = productDoc.data() as Map<String, dynamic>;
                  final productName =
                      (productData['name'] as String?)?.toLowerCase() ?? '';
                  final search = _searchQuery.toLowerCase();

                  // Checks if the product name CONTAINS the search query (case-insensitive)
                  return productName.contains(search);
                }).toList();
                // --- END LOGIC ---

                if (filteredProducts.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Text(
                          'No products found matching your search term.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }

                return SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 3,
                    mainAxisSpacing: 5,
                    childAspectRatio: 3 / 4,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final productDoc =
                      filteredProducts[index]; // Use the filtered list
                      final productData =
                      productDoc.data() as Map<String, dynamic>;

                      // Conversion for price
                      final price =
                          (productData['price'] as num?)?.toDouble() ?? 0.0;

                      return ProductCard(
                        productName: (productData['name'] as String?) ??
                            'Unknown Product',
                        price: price,
                        imageUrl: (productData['imageUrl'] as String?) ?? '',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => ProductDetailScreen(
                                productData: productData,
                                productId: productDoc.id,
                              ),
                            ),
                          );
                        },
                      );
                    },
                    childCount:
                    filteredProducts.length, // Use the count of the filtered list
                  ),
                );
              },
            ),
          ),
        ],
      ),
      // Floating Action Button remains the same
      floatingActionButton: _userRole == 'user' && _currentUser != null
          ? StreamBuilder<DocumentSnapshot>(
        stream: _firestore
            .collection('chats')
            .doc(_currentUser.uid)
            .snapshots(),
        builder: (context, snapshot) {
          int unreadCount = 0;
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data();
            if (data != null) {
              unreadCount =
                  (data as Map<String, dynamic>)['unreadByUserCount'] ?? 0;
            }
          }
          return Badge(
            label: Text('$unreadCount'),
            isLabelVisible: unreadCount > 0,
            child: FloatingActionButton.extended(
              icon: const Icon(Icons.support_agent),
              label: const Text('Contact Admin'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(
                      chatRoomId: _currentUser.uid,
                    ),
                  ),
                );
                            },
            ),
          );
        },
      )
          : null,
    );
  }
}