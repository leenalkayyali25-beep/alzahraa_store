import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';

class FavoritesProvider with ChangeNotifier {
  final _store = StoreService();
  List<ProductModel> _items = [];
  bool _isLoading = false;

  List<ProductModel> get items => _items;
  bool get isLoading => _isLoading;
  int get count => _items.length;

  FavoritesProvider() {
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    _isLoading = true;
    notifyListeners();
    try {
      _items = await _store.getWishlist();
    } catch (e) {
      print("Error loading favorites: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isFavorite(int productId) {
    return _items.any((p) => p.id == productId);
  }

  Future<void> toggleFavorite(ProductModel product) async {
    final isFav = isFavorite(product.id);
    
    // 1. تحديث محلي فوري (Optimistic UI)
    if (isFav) {
      _items.removeWhere((p) => p.id == product.id);
    } else {
      _items.add(product);
    }
    notifyListeners();

    try {
      // 2. إرسال الطلب للسيرفر (الـ API تعمل كـ Toggle)
      await _store.toggleWishlist(product.id);
    } catch (e) {
      // 3. التراجع في حال حدوث خطأ
      if (isFav) {
        _items.add(product);
      } else {
        _items.removeWhere((p) => p.id == product.id);
      }
      notifyListeners();
      rethrow;
    }
  }
}
