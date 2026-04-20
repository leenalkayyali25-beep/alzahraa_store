import '../core/api_client.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class StoreService {
  final _api = ApiClient();
  static const String _homeCacheKey = 'home_data_cache';
  static const String _productCachePrefix = 'product_cache_';

  Future<HomeData> getHome() async {
    List<ProductModel> featured = [];
    List<ProductModel> newest = [];
    List<ProductModel> bestSellers = [];
    List<CategoryModel> categories = [];

    // 1. جلب الأقسام
    try {
      final categoriesResponse = await _api.get('/categories');
      dynamic catData = categoriesResponse['data'] ?? categoriesResponse['categories'] ?? categoriesResponse;
      
      if (catData is List) {
        categories = catData
            .whereType<Map<String, dynamic>>()
            .map((e) => CategoryModel.fromJson(e))
            .toList();
      }
    } catch (e) {
      print(' Error fetching categories: $e');
    }

    // 2. جلب المنتجات وتوزيعها بمرونة عالية
    try {
      final response = await _api.get('/products');
      // نفحص محتوى الـ response بالكامل
      final dynamic dataNode = response['data'] ?? response;
      
      if (dataNode is Map) {
        // قراءة الأقسام المقسمة (مثل JSON الذي أرسلته)
        featured = _parseList(dataNode['featured_products'] ?? dataNode['featured']);
        newest = _parseList(dataNode['new_products'] ?? dataNode['new'] ?? dataNode['newest']);
        bestSellers = _parseList(dataNode['bestseller_products'] ?? dataNode['best_sellers'] ?? dataNode['bestsellers']);
        
        // إذا كانت الأقسام فارغة، نبحث عن أي قائمة عامة ونوزعها نحن
        if (featured.isEmpty && newest.isEmpty) {
          final List<ProductModel> all = _parseList(dataNode['products'] ?? dataNode['items'] ?? dataNode['data'] ?? []);
          if (all.isNotEmpty) {
            featured = all.where((p) => p.isFeatured).toList();
            newest = all.where((p) => p.isNewArrival).toList();
            bestSellers = all.where((p) => p.isBestSeller).toList();
            
            // ضمان ظهور بيانات حتى لو لم تكن الخصائص مفعلة
            if (featured.isEmpty) featured = all.take(10).toList();
            if (newest.isEmpty) newest = all.reversed.take(10).toList();
          }
        }
      } else if (dataNode is List) {
        // في حال أرسل السيرفر قائمة مباشرة
        final all = _parseList(dataNode);
        featured = all.where((p) => p.isFeatured).toList();
        newest = all.where((p) => p.isNewArrival).toList();
        bestSellers = all.where((p) => p.isBestSeller).toList();
        if (featured.isEmpty) featured = all.take(10).toList();
      }
    } catch (e) {
      print(' Error fetching products: $e');
    }

    final homeData = HomeData(
      rootCategories: categories,
      featuredProducts: featured,
      newArrivals: newest,
      bestSellers: bestSellers,
    );

    // تحديث التخزين المؤقت في حال نجاح الجلب
    if (categories.isNotEmpty || featured.isNotEmpty) {
      _cacheHomeData(homeData);
    }

    return homeData;
  }

  Future<void> _cacheHomeData(HomeData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> jsonData = {
        'categories': data.rootCategories.map((e) => e.toJson()).toList(),
        'featured': data.featuredProducts.map((e) => e.toJson()).toList(),
        'newArrivals': data.newArrivals.map((e) => e.toJson()).toList(),
        'bestSellers': data.bestSellers.map((e) => e.toJson()).toList(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      await prefs.setString(_homeCacheKey, jsonEncode(jsonData));
    } catch (e) {}
  }

  Future<HomeData?> getCachedHome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? cachedString = prefs.getString(_homeCacheKey);
      if (cachedString == null) return null;
      final Map<String, dynamic> jsonData = jsonDecode(cachedString);
      return HomeData(
        rootCategories: (jsonData['categories'] as List).map((e) => CategoryModel.fromJson(e)).toList(),
        featuredProducts: (jsonData['featured'] as List).map((e) => ProductModel.fromJson(e)).toList(),
        newArrivals: (jsonData['newArrivals'] as List).map((e) => ProductModel.fromJson(e)).toList(),
        bestSellers: (jsonData['bestSellers'] as List).map((e) => ProductModel.fromJson(e)).toList(),
      );
    } catch (e) { return null; }
  }

  Future<ProductModel> getProductBySlug(String slug) async {
    try {
      final response = await _api.get('/products/$slug');
      final data = response['data'] ?? response;
      final productJson = data['product'] ?? data;
      if (productJson is Map<String, dynamic>) {
        final product = ProductModel.fromJson(productJson);
        _cacheProduct(product);
        return product;
      }
      throw Exception('Invalid data');
    } catch (e) {
      final cached = await getCachedProduct(slug);
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<void> _cacheProduct(ProductModel product) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_productCachePrefix${product.slug}', jsonEncode(product.toJson()));
    } catch (e) {}
  }

  Future<ProductModel?> getCachedProduct(String slug) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? cached = prefs.getString('$_productCachePrefix$slug');
      if (cached != null) return ProductModel.fromJson(jsonDecode(cached));
    } catch (e) {}
    return null;
  }

  List<ProductModel> _parseList(dynamic list) {
    if (list == null || list is! List) return [];
    final List<ProductModel> result = [];
    for (var item in list) {
      if (item is Map<String, dynamic>) {
        try {
          final productData = item['product'] ?? item;
          if (productData is Map<String, dynamic> && (productData.containsKey('id') || productData.containsKey('slug'))) {
            result.add(ProductModel.fromJson(productData));
          }
        } catch (e) {}
      }
    }
    return result;
  }

  Future<List<CategoryModel>> getCategories() async {
    try {
      final response = await _api.get('/categories');
      dynamic catData = response['data'] ?? response['categories'] ?? response;
      if (catData is List) {
        return catData.whereType<Map<String, dynamic>>().map((e) => CategoryModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) { return []; }
  }

  Future<CategoryPageData> getCategoryBySlug(CategoryModel category, {Map<String, String>? queryParams}) async {
    final params = <String, String>{...?queryParams};
    params['category'] = category.id.toString();
    final result = await search(queryParams: params);
    return CategoryPageData(
      category: category,
      products: result.products,
      brands: [], priceRange: {},
      currentPage: result.currentPage, lastPage: result.lastPage, total: result.total,
    );
  }

  Future<SearchResult> search({String? q, Map<String, String>? queryParams}) async {
    try {
      final params = <String, String>{...?queryParams};
      if (q != null && q.isNotEmpty) params['q'] = q;
      final response = await _api.get('/search', queryParams: params.isNotEmpty ? params : null);
      
      List<dynamic> rawList = [];
      int currentPage = 1, lastPage = 1, total = 0;

      void extract(dynamic node) {
        if (node == null || rawList.isNotEmpty) return;
        if (node is Map) {
          if (node['products'] is Map && node['products']['data'] is List) {
            final p = node['products'];
            rawList = p['data'];
            currentPage = int.tryParse(p['current_page']?.toString() ?? '1') ?? 1;
            lastPage = int.tryParse(p['last_page']?.toString() ?? '1') ?? 1;
            total = int.tryParse(p['total']?.toString() ?? '0') ?? rawList.length;
            return;
          }
          if (node['data'] is List) { rawList = node['data']; return; }
          if (node['products'] is List) { rawList = node['products']; return; }
          if (node['data'] != null) extract(node['data']);
          if (rawList.isEmpty && node['products'] != null) extract(node['products']);
        } else if (node is List) { rawList = node; }
      }

      extract(response);
      final products = rawList.whereType<Map<String, dynamic>>().map((e) => ProductModel.fromJson(e)).toList();
      return SearchResult(products: products, currentPage: currentPage, lastPage: lastPage, total: total == 0 ? products.length : total);
    } catch (e) { return SearchResult(products: [], currentPage: 1, lastPage: 1, total: 0); }
  }

  Future<Map<String, dynamic>> getCart() async {
    try { return await _api.get('/cart'); } catch (e) { return {}; }
  }

  Future<void> addToCart(int productId, int quantity) async {
    await _api.post('/cart', body: {'product_id': productId, 'quantity': quantity});
  }

  Future<void> updateCartQuantity(int productId, int quantity) async {
    await _api.post('/cart/update', body: {'product_id': productId, 'quantity': quantity});
  }

  Future<void> removeFromCart(int productId) async {
    await _api.post('/cart/remove', body: {'product_id': productId});
  }

  Future<void> clearCart() async { await _api.post('/cart/clear'); }

  Future<Map<String, dynamic>> checkout(Map<String, dynamic> checkoutData) async {
    return await _api.post('/checkout', body: checkoutData);
  }

  Future<List<OrderModel>> getOrders() async {
    try {
      final response = await _api.get('/orders', queryParams: {'per_page': '100'});
      dynamic rawData = response['data'] ?? response['orders'] ?? response;
      if (rawData is Map) rawData = rawData['data'];
      if (rawData is List) {
        return rawData.whereType<Map<String, dynamic>>().map((e) => OrderModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) { return []; }
  }

  Future<OrderModel> getOrderDetails(int orderId) async {
    final response = await _api.get('/orders/$orderId');
    final data = response['data'] ?? response['order'] ?? response;
    if (data is Map<String, dynamic>) return OrderModel.fromJson(data);
    throw Exception('Invalid order data');
  }

  Future<List<ProductModel>> getWishlist() async {
    try {
      final response = await _api.get('/wishlist');
      dynamic listData = response['data'] ?? response['wishlist'] ?? response;
      if (listData is Map) listData = listData['data'];
      return _parseList(listData);
    } catch (e) { return []; }
  }

  Future<void> toggleWishlist(int productId) async {
    await _api.post('/wishlist/$productId');
  }
}

class HomeData {
  final List<CategoryModel> rootCategories;
  final List<ProductModel> featuredProducts;
  final List<ProductModel> newArrivals;
  final List<ProductModel> bestSellers;
  HomeData({required this.rootCategories, required this.featuredProducts, required this.newArrivals, required this.bestSellers});
}

class CategoryPageData {
  final CategoryModel category;
  final List<ProductModel> products;
  final List<Map<String, dynamic>> brands;
  final Map<String, dynamic> priceRange;
  final int currentPage, lastPage, total;
  CategoryPageData({required this.category, required this.products, required this.brands, required this.priceRange, required this.currentPage, required this.lastPage, required this.total});
}

class SearchResult {
  final List<ProductModel> products;
  final int currentPage, lastPage, total;
  SearchResult({required this.products, required this.currentPage, required this.lastPage, required this.total});
}
