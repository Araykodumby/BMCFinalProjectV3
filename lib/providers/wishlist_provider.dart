import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/utils/stock_notification_helper.dart';

class WishlistItem {
  final String productId;
  final String name;
  final double price;
  final String imageUrl;
  final int stock;

  WishlistItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.stock,
  });

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'imageUrl': imageUrl,
      'stock': stock,
    };
  }

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    return WishlistItem(
      productId: json['productId'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      imageUrl: json['imageUrl'] as String,
      stock: json['stock'] as int? ?? 0,
    );
  }
}

class WishlistProvider with ChangeNotifier {
  List<WishlistItem> _items = <WishlistItem>[];
  String? _userId;
  StreamSubscription<User?>? _authSubscription;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<WishlistItem> get items => _items;
  int get itemCount => _items.length;

  WishlistProvider() {
    debugPrint('WishlistProvider created.');
  }

  void initializeAuthListener() {
    debugPrint('WishlistProvider auth listener initialized');

    final User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      debugPrint('User already logged in: ${currentUser.uid}. Fetching wishlist...');
      _userId = currentUser.uid;
      _fetchWishlist();
    }

    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        debugPrint('User logged out, clearing wishlist.');
        _userId = null;
        _items = [];
        notifyListeners();
      } else {
        if (_userId != user.uid) {
          debugPrint('User logged in: ${user.uid}. Fetching wishlist...');
          _userId = user.uid;
          _fetchWishlist();
        }
      }
    });
  }

  Future<void> _fetchWishlist() async {
    if (_userId == null) return;
    try {
      final doc = await _firestore.collection('wishlists').doc(_userId).get();

      if (doc.exists && doc.data()!['items'] != null) {
        final List<dynamic> wishlistData = doc.data()!['items'] as List<dynamic>;
        _items = wishlistData
            .map((item) => WishlistItem.fromJson(item as Map<String, dynamic>))
            .toList();
        debugPrint('Wishlist fetched successfully: ${_items.length} items');
      } else {
        _items = [];
      }
    } catch (e) {
      debugPrint('Error fetching wishlist: $e');
      _items = [];
    }
    notifyListeners();
  }

  Future<void> _saveWishlist() async {
    if (_userId == null) return;
    try {
      final List<Map<String, dynamic>> wishlistData =
          _items.map((item) => item.toJson()).toList();

      await _firestore.collection('wishlists').doc(_userId).set({
        'items': wishlistData,
      });
      debugPrint('Wishlist saved to Firestore');
    } catch (e) {
      debugPrint('Error saving wishlist: $e');
    }
  }

  Future<void> addItem({
    required String productId,
    required String name,
    required double price,
    required String imageUrl,
    required int stock,
  }) async {
    if (_items.any((item) => item.productId == productId)) {
      debugPrint('Item already in wishlist');
      return;
    }

    _items.add(WishlistItem(
      productId: productId,
      name: name,
      price: price,
      imageUrl: imageUrl,
      stock: stock,
    ));
    await _saveWishlist();
    
    // Notify admin if the item is out of stock
    if (stock <= 0 && _userId != null) {
      await notifyAdminWishlistOutOfStock(
        productId: productId,
        productName: name,
        userId: _userId!,
      );
    }
    
    notifyListeners();
  }

  Future<void> removeItem(String productId) async {
    _items.removeWhere((item) => item.productId == productId);
    await _saveWishlist();
    notifyListeners();
  }

  bool isInWishlist(String productId) {
    return _items.any((item) => item.productId == productId);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}





