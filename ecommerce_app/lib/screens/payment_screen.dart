import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/order_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 1. An enum to represent our different payment methods
enum PaymentMethod { card, gcash, bank }

class PaymentScreen extends StatefulWidget {
  final double totalAmount;
  const PaymentScreen({super.key, required this.totalAmount});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _selectedMethod = PaymentMethod.card;
  bool _isLoading = false;

  // ⭐ CRITICAL FIX: Ensure the cart is loaded before placing the order
  Future<void> _processPayment() async {
    setState(() {
      _isLoading = true;
    });

    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    try {

      await cartProvider.fetchCart();

      // // --- DEBUGGING STEP 1 ---
      // print('Before Fetch - Local Items Count: ${cartProvider.items.length}');
      // print('Before Fetch - Total Amount on Screen: ${widget.totalAmount}');
      //
      // // 1. CRITICAL STEP: Always ensure the cart is loaded from Firestore first.
      //
      // // --- DEBUGGING STEP 2 ---
      // print('After Fetch - New Local Items Count: ${cartProvider.items.length}');
      //
      // // 2. CHECK: After fetching, if the cart is still empty, stop the process.
      if (cartProvider.items.isEmpty) {
        throw Exception('The cart is empty. Please check your items and try again.');
      }

      // ... rest of your successful logic ...

      await Future.delayed(const Duration(seconds: 3));
      // 3. SUCCESS: If the mock API call succeeds, we place the order.
      await cartProvider.placeOrder();
      await cartProvider.clearCart();

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const OrderSuccessScreen()),
              (route) => false,
        );
      }
      // ... continue to clearCart() and navigation ...

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to place order: ${e.toString()}')),
      );
      // ... error handling ...
    } finally {
      f (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      // ... finally block ...
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Use the Philippine Peso sign (₱)
    final String formattedTotal = '₱${widget.totalAmount.toStringAsFixed(2)}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Payment'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 2. Show the total amount
            const Text(
              'Total Amount:',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              formattedTotal,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Colors.deepPurple,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 24),
            const Divider(),

            // 3. Payment method selection
            const Text(
              'Select Payment Method:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            // 4. RadioListTile for Card
            RadioListTile<PaymentMethod>(
              title: const Text('Credit/Debit Card'),
              secondary: const Icon(Icons.credit_card),
              value: PaymentMethod.card,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),

            // 5. RadioListTile for GCash
            RadioListTile<PaymentMethod>(
              title: const Text('GCash'),
              // We use a generic icon, but you could add a real logo here
              secondary: const Icon(Icons.phone_android),
              value: PaymentMethod.gcash,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),

            // 6. RadioListTile for Bank Transfer
            RadioListTile<PaymentMethod>(
              title: const Text('Bank Transfer'),
              secondary: const Icon(Icons.account_balance),
              value: PaymentMethod.bank,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),

            const SizedBox(height: 32),

            // 7. The "Pay Now" button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              // 8. Disable button when loading
              onPressed: _isLoading ? null : _processPayment,
              child: _isLoading
                  ? const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              )
                  : Text('Pay Now ($formattedTotal)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}