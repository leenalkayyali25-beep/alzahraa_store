import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';

class CartItem {
  final ProductModel product;
  int quantity;
  
  CartItem({required this.product, this.quantity = 1});
  
  double get lineTotal => product.priceRetail * quantity;

  Map<String, dynamic> toJson() => {
    'product': product.toJson(),
    'quantity': quantity,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    product: ProductModel.fromJson(json['product']),
    quantity: json['quantity'],
  );
}

class CartProvider with ChangeNotifier {
  final _storeService = StoreService();
  List<CartItem> _items = [];
  bool _isLoading = false;

  CartProvider() {
    _loadCart();
  }

  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.fold(0, (sum, i) => sum + i.quantity);
  double get subtotal => _items.fold(0.0, (sum, i) => sum + i.lineTotal);
  bool get isLoading => _isLoading;

  void add(ProductModel product, [int quantity = 1]) async {
    final index = _items.indexWhere((i) => i.product.id == product.id);
    if (index >= 0) {
      _items[index].quantity += quantity;
      try {
        await _storeService.updateCartQuantity(product.id, _items[index].quantity);
      } catch (e) {}
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
      try {
        await _storeService.addToCart(product.id, quantity);
      } catch (e) {}
    }
    _saveCartLocally();
    notifyListeners();
  }

  void updateQuantity(int productId, int quantity) async {
    if (quantity <= 0) {
      remove(productId);
      return;
    }
    final index = _items.indexWhere((i) => i.product.id == productId);
    if (index >= 0) {
      _items[index].quantity = quantity;
      notifyListeners();
      _saveCartLocally();
      try {
        await _storeService.updateCartQuantity(productId, quantity);
      } catch (e) {
        debugPrint('Error updating quantity on server: $e');
      }
    }
  }

  void remove(int productId) async {
    _items.removeWhere((i) => i.product.id == productId);
    notifyListeners();
    _saveCartLocally();
    try {
      await _storeService.removeFromCart(productId);
    } catch (e) {
      debugPrint('Error removing from server: $e');
    }
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('shopping_cart');
    await prefs.remove('cart_last_update');
    try {
      await _storeService.clearCart();
    } catch (e) {
      debugPrint('Error clearing cart on server: $e');
    }
  }

  Future<Map<String, dynamic>> checkout(Map<String, dynamic> checkoutData) async {
    _isLoading = true;
    notifyListeners();
    try {
      final itemsData = _items.map((i) => {
        'product_id': i.product.id,
        'qty': i.quantity
      }).toList();
      
      final Map<String, dynamic> dataToSend = Map.from(checkoutData);
      dataToSend['items'] = itemsData;
      
      final result = await _storeService.checkout(dataToSend);
      
      await clear();
      
      return result;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveCartLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String cartData = jsonEncode(_items.map((i) => i.toJson()).toList());
      await prefs.setString('shopping_cart', cartData);
      await prefs.setString('cart_last_update', DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Error saving cart locally: $e');
    }
  }

  Future<void> _loadCart() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? cartData = prefs.getString('shopping_cart');
      
      if (cartData != null) {
        final List<dynamic> decoded = jsonDecode(cartData);
        _items = decoded.map((i) => CartItem.fromJson(i)).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading cart: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
