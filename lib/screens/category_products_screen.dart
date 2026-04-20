import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/store_service.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class CategoryProductsScreen extends StatefulWidget {
  final CategoryModel category;

  const CategoryProductsScreen({super.key, required this.category});

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  final _store = StoreService();
  final ScrollController _scrollController = ScrollController();
  
  bool _loading = true;
  bool _loadingMore = false;
  List<ProductModel> _products = [];
  int _currentPage = 1;
  int _lastPage = 1;
  String _sort = 'all';

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_loadingMore && _currentPage < _lastPage) {
        _load(loadMore: true);
      }
    }
  }

  Future<void> _load({bool loadMore = false}) async {
    if (loadMore) {
      setState(() => _loadingMore = true);
    } else {
      setState(() => _loading = true);
    }

    try {
      final params = <String, String>{};
      if (loadMore) params['page'] = '${_currentPage + 1}';
      
      if (_sort == 'newest_filter') {
        params['new'] = '1';
      } else if (_sort == 'bestseller') {
        params['bestseller'] = '1';
      } else if (_sort == 'price_asc') {
        params['sort'] = 'price_low';
      } else if (_sort == 'price_desc') {
        params['sort'] = 'price_high';
      }

      final data = await _store.getCategoryBySlug(
        widget.category,
        queryParams: params,
      );
      
      setState(() {
        if (loadMore) {
          _products.addAll(data.products);
          _currentPage = data.currentPage;
        } else {
          _products = data.products;
          _currentPage = data.currentPage;
        }
        _lastPage = data.lastPage;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AppTheme.primary),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(
          widget.category.displayName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: Colors.black87),
            onSelected: (value) {
              setState(() => _sort = value);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('الأحدث')),
              PopupMenuItem(value: 'bestseller', child: Text('الأكثر مبيعاً')),
              PopupMenuItem(value: 'price_asc', child: Text('السعر: من الأقل')),
              PopupMenuItem(value: 'price_desc', child: Text('السعر: من الأعلى')),
            ],
          ),
        ],
      ),
      body: _loading && _products.isEmpty
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
        onRefresh: () => _load(),
        color: AppTheme.primary,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            if (_products.isEmpty)
              const SliverFillRemaining(
                child: Center(child: Text('لا توجد منتجات في هذا القسم')),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.68,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => ProductCard(
                      product: _products[i],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: _products[i].slug)),
                      ),
                    ),
                    childCount: _products.length,
                  ),
                ),
              ),
            if (_loadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 50)),
          ],
        ),
      ),
    );
  }
}
