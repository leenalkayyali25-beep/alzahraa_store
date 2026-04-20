import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../services/store_service.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final int? initialCategoryId;
  final String? initialSort;
  const SearchScreen({super.key, this.initialCategoryId, this.initialSort});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _store = StoreService();
  final _query = TextEditingController();
  bool _loading = false;
  List<ProductModel> _products = [];
  List<CategoryModel> _categories = [];
  int? _selectedCategoryId;
  int _currentPage = 1;
  int _lastPage = 1;
  late String _sort;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _sort = widget.initialSort ?? 'all';
    _loadCategories();
    _search();
  }

  Future<void> _loadCategories() async {
    final cats = await _store.getCategories();
    if (mounted) {
      setState(() => _categories = cats);
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search({bool loadMore = false}) async {
    final q = _query.text.trim();
    
    if (!loadMore) setState(() => _loading = true);
    
    try {
      final Map<String, String> params = {};
      if (loadMore) params['page'] = '${_currentPage + 1}';
      if (_selectedCategoryId != null) params['category'] = '$_selectedCategoryId';

      if (_sort == 'new') {
        params['new'] = '1';
      } else if (_sort == 'bestseller') {
        params['bestseller'] = '1';
      } else if (_sort == 'price_low') {
        params['sort'] = 'price_low';
      } else if (_sort == 'price_high') {
        params['sort'] = 'price_high';
      }

      final result = await _store.search(
        q: q.isEmpty ? null : q,
        queryParams: params,
      );

      setState(() {
        if (loadMore) {
          _products = [..._products, ...result.products];
          _currentPage = result.currentPage;
        } else {
          _products = result.products;
          _currentPage = result.currentPage;
        }
        _lastPage = result.lastPage;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AppTheme.primary),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: widget.initialCategoryId == null && widget.initialSort == null,
          decoration: InputDecoration(
            hintText: 'ابحث عن منتج...',
            border: InputBorder.none,
            suffixIcon: IconButton(
              icon: const Icon(Icons.search_rounded),
              onPressed: () => _search(),
            ),
          ),
          onSubmitted: (_) => _search(),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: AppTheme.primary),
            initialValue: _sort,
            onSelected: (value) {
              setState(() => _sort = value);
              _search();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('الكل')),
              PopupMenuItem(value: 'new', child: Text('وصل حديثاً')),
              PopupMenuItem(value: 'bestseller', child: Text('الأكثر مبيعاً')),
              PopupMenuItem(value: 'price_low', child: Text('السعر: من الأقل')),
              PopupMenuItem(value: 'price_high', child: Text('السعر: من الأعلى')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_categories.isNotEmpty)
            Container(
              height: 50,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _categories.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildCategoryChip(null, 'الكل');
                  }
                  final cat = _categories[index - 1];
                  return _buildCategoryChip(cat.id, cat.displayName);
                },
              ),
            ),
          
          Expanded(
            child: _loading && _products.isEmpty
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : _products.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.withOpacity(0.5)),
                            const SizedBox(height: 16),
                            Text(
                              'لا توجد نتائج بحث',
                              style: TextStyle(color: Colors.grey[600], fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _products.length,
                        itemBuilder: (context, i) {
                          final p = _products[i];
                          return ProductCard(
                            product: p,
                            onTap: () => Navigator.push(
                              context, 
                              MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: p.slug))
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: _products.isNotEmpty && _currentPage < _lastPage
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _loading ? null : () => _search(loadMore: true),
                  child: _loading 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                      : const Text('عرض المزيد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildCategoryChip(int? id, String label) {
    final isSelected = _selectedCategoryId == id;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _selectedCategoryId = id);
          _search();
        },
        selectedColor: AppTheme.primary,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textPrimary,
          fontSize: 12,
        ),
      ),
    );
  }
}
