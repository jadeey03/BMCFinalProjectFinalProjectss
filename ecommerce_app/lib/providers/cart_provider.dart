import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- CartItem Model (Updated for Firestore) ---
class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  // 1. A method to convert our CartItem object into a Map (for saving to Firestore)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  // 2. A factory constructor to create a CartItem from a Map (for fetching from Firestore)
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      name: json['name'],
      price: json['price'],
      quantity: json['quantity'],
    );
  }
}

// --- CartProvider ---
class CartProvider with ChangeNotifier {
  List<CartItem> _items = [];
  String? _userId;
  StreamSubscription? _authSubscription;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CartProvider() {
    print('CartProvider created.');
  }

  void initializeAuthListener() {
    print('CartProvider auth listener initialized');
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        print('User logged out, clearing cart.');
        _userId = null;
        _items = [];
      } else {
        print('User logged in: ${user.uid}. Fetching cart...');
        _userId = user.uid;
        // Call the public fetch method here
        fetchCart();
      }
      notifyListeners();
    });
  }

  // dispose() METHOD: Cancels the stream listener to prevent memory leaks.
  @override
  void dispose() {
    _authSubscription?.cancel(); // Cancel the auth listener
    super.dispose();
  }

  // --- Utility Methods (Firestore Sync) ---

  // ⭐ FIX: Renamed from _fetchCart to public fetchCart.
  // This is used by PaymentScreen to ensure the cart is loaded before payment.
  Future<void> fetchCart() async {
    if (_userId == null) return;

    try {
      // 1. Get the user's specific cart document
      final doc = await _firestore.collection('userCarts').doc(_userId).get();

      if (doc.exists && doc.data()!['cartItems'] != null) {
        // 2. Get the list of items from the document
        final List<dynamic> cartData = doc.data()!['cartItems'];
        // 3. Convert that list of Maps into our List<CartItem>
        _items = cartData.map((item) => CartItem.fromJson(item)).toList();
        print('Cart fetched successfully: ${_items.length} items');
      } else {
        // 4. The user has no saved cart, start with an empty one
        _items = [];
        print('User has no saved cart or cart is empty.');
      }
    } catch (e) {
      print('Error fetching cart: $e');
      _items = [];
    }
    notifyListeners();
  }

  // 9. Saves the current local cart to Firestore
  Future<void> _saveCart() async {
    if (_userId == null) return;

    try {
      // 1. Convert our List<CartItem> into a List<Map>
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      print('Attempting to save Cart Data: $cartData');
      // 2. Find the user's document and set the 'cartItems' field
      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': cartData,
      });

      print('Cart saved to Firestore');
    } catch (e) {
      print('Error saving cart: $e');
    }
  }

  // --- Getters (UPDATED FOR VAT) ---

  List<CartItem> get items => _items;

  double get subtotal { // Renamed from totalPrice
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  double get vat {
    return subtotal * 0.12; // 12% of the subtotal
  }

  double get totalPriceWithVat {
    return subtotal + vat;
  }

  int get itemCount {
    return _items.fold(0, (total, item) => total + item.quantity);
  }

  double get totalPrice {
    return subtotal;
  }


  // --- Public Methods (Modified to call _saveCart()) ---

  void addItem(String id, String name, double price, int quantity) {
    var index = _items.indexWhere((item) => item.id == id);

    if (index != -1) {
      // 4. YES: Add the new quantity to the existing quantity
      _items[index].quantity += quantity;
    } else {
      // 5. NO: Add the item with the specified quantity
      _items.add(CartItem(
        id: id,
        name: name,
        price: price,
        quantity: quantity, // Use the quantity from the parameter
      ));
    }

    _saveCart(); // Saves the change to Firestore
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.removeWhere((item) => item.id == productId);

    _saveCart(); // Saves the change to Firestore
    notifyListeners();
  }

  // Creates an order in the 'orders' collection
  Future<void> placeOrder() async {
    // Check if we have a user and items
    if (_userId == null || _items.isEmpty) {
      // This is the line throwing your exception! It is triggered when _items is empty.
      throw Exception('Cart is empty or user is not logged in.');
    }

    try {
      // Convert our List<CartItem> to a List<Map> using toJson()
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      // Get all our new calculated values
      final double sub = subtotal;
      final double v = vat;
      final double total = totalPriceWithVat;
      final int count = itemCount;

      // Update the data we save to Firestore
      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'subtotal': sub, // Save subtotal
        'vat': v,      // Save VAT
        'totalPrice': total, // Save VAT-inclusive total
        'itemCount': count,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      // (Note: clearCart() is called from the UI after this succeeds)
    } catch (e) {
      print('Error placing order: $e');
      rethrow;
    }
  }

  // Clears the cart locally AND in Firestore
  Future<void> clearCart() async {
    // 10. Clear the local list
    _items = [];

    // 11. If logged in, clear the Firestore cart as well
    if (_userId != null) {
      try {
        // 12. Set the 'cartItems' field in their cart doc to an empty list
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
        print('Firestore cart cleared.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }

    // 13. Notify all listeners (this will clear the UI)
    notifyListeners();
  }
}