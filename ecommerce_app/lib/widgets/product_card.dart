import 'package:flutter/material.dart';

// Used for displaying a product in a grid or list view.
class ProductCard extends StatelessWidget {
  final String productName;
  final double price;
  final String imageUrl;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.productName,
    required this.price,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Wrap the card in an InkWell to handle taps
    return InkWell(
      onTap: onTap, // Use the required onTap callback
      // The Card will get its style from our new 'cardTheme'
      child: Card(
        // The theme's 'clipBehavior' will handle the clipping
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ❌ REMOVE THE Expanded WIDGET
            // Give the image a specific height or let it size naturally.
            // Using a SizedBox here is the best practice for a product card image.
            SizedBox(
              height: 140,
              width: 10,// ✅ Set a reasonable, fixed height for the image
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover, // This makes the image fill its box

                // Show a loading spinner
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },

                // Show an error icon
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.broken_image, size: 40, color: Colors.black),
                  );
                },
              ),
            ),

            // ❌ REMOVE THE Expanded WIDGET
            // Let the text content size itself based on its padding and content.
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                // The main Column (of the Card) now has a fixed-height image
                // and a Column whose height is determined by its content.
                children: [
                  // Product Name
                  Text(
                    productName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // Using Spacer() is only safe when the parent (this Column)
                  // is inside an Expanded/Flexible widget. Since we removed
                  // the Expanded, let's use a SizedBox for consistent spacing.
                  const SizedBox(height: 4.0),

                  // Price
                  Text(
                    '₱${price.toStringAsFixed(2)}',
                    style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey[800],
                        fontWeight: FontWeight.bold
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}