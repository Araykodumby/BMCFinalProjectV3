import 'package:ecommerce_app/providers/wishlist_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ProductCard extends StatelessWidget {
  final String productId;
  final String productName;
  final double price;
  final String imageUrl;
  final int stock;
  final VoidCallback onTap;
  final String userRole; // Add userRole parameter

  const ProductCard({
    super.key,
    required this.productId,
    required this.productName,
    required this.price,
    required this.imageUrl,
    required this.stock,
    required this.onTap,
    this.userRole = 'user', // Default to 'user' if not provided
  });

  @override
  Widget build(BuildContext context) {
    // 1. The Card will get its style from our new 'cardTheme'
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12), // Match card border radius
      child: Card(
        // 2. The theme's 'clipBehavior' will handle the clipping
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 3. This Expanded makes the image take up most of the space
            Expanded(
              flex: 3, // Give the image 3 "parts" of the space
              child: Stack(
                children: [
                  Image.network(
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
                    child: Icon(Icons.broken_image, size: 40, color: Colors.grey),
                  );
                },
              ),
                  // Wishlist button overlay - Only show for non-admin users
                  if (userRole != 'admin')
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Consumer<WishlistProvider>(
                      builder: (context, wishlist, child) {
                        final isInWishlist = wishlist.isInWishlist(productId);
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: Icon(
                              isInWishlist ? Icons.favorite : Icons.favorite_border,
                              color: isInWishlist ? Colors.red : Colors.grey[700],
                              size: 20,
                            ),
                            onPressed: () {
                              if (isInWishlist) {
                                wishlist.removeItem(productId);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Removed from wishlist'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              } else {
                                wishlist.addItem(
                                  productId: productId,
                                  name: productName,
                                  price: price,
                                  imageUrl: imageUrl,
                                  stock: stock,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Added to wishlist'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              }
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            iconSize: 20,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            // 4. This Expanded holds the text
            Expanded(
              flex: 2, // Give the text 2 "parts" of the space
              child: Padding(
                padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    // Product Name
                  Text(
                    productName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 2, // Allow two lines for the name
                    overflow: TextOverflow.ellipsis,
                  ),
                    const Spacer(), // 5. Pushes the price to the bottom
                    // Stock
                    Text(
                      stock > 0 ? 'In Stock: $stock' : 'Out of Stock',
                      style: TextStyle(
                        fontSize: 12,
                        color: stock > 0 ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  const SizedBox(height: 4),
                    // Price
                  Text(
                    '₱${price.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey[800],
                        fontWeight: FontWeight.bold,
                      ),
                  ),
                ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


