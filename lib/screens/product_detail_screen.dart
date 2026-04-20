import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/product_model.dart';
import '../providers/cart_provider.dart';
import '../services/store_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final String slug;

  const ProductDetailScreen({super.key, required this.slug});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _store = StoreService();
  bool _loading = true;
  ProductModel? _product;
  int _currentImageIndex = 0;
  bool _isDescriptionExpanded = false;
  final Set<int> _expandedIndices = {}; 
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  // دالة لجلب البيانات المخزنة أولاً لفتح الصفحة فوراً
  Future<void> _loadInitialData() async {
    // 1. محاولة جلب النسخة المخزنة من المنتج
    final cachedProduct = await _store.getCachedProduct(widget.slug);
    if (cachedProduct != null && mounted) {
      setState(() {
        _product = cachedProduct;
        _loading = false; // التوقف عن إظهار التحميل لأن لدينا بيانات مخزنة
      });
    }

    // 2. طلب البيانات الأحدث من السيرفر لتحديث التفاصيل (مثل السعر أو الكمية)
    _load();
  }

  Future<void> _load() async {
    if (_product == null) setState(() => _loading = true);
    
    try {
      final p = await _store.getProductBySlug(widget.slug);
      if (mounted) {
        setState(() {
          _product = p;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && _product == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'تفاصيل المنتج',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Cairo'),
        ),
        centerTitle: true,
      ),
      body: _loading && _product == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _product == null
          ? const Center(child: Text('المنتج غير متوفر'))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppTheme.accent,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageGallery(),
                    _buildContent(),
                    if (_product!.attributes != null && _product!.attributes!.isNotEmpty)
                      _buildModernTechnicalSpecs(),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: _product != null ? _buildBottomBar() : null,
    );
  }

  Widget _buildImageGallery() {
    final p = _product!;
    List<String> imageUrls = (p.images != null && p.images!.isNotEmpty)
        ? p.images!
        : [p.imageUrl ?? ""];

    return Column(
      children: [
        CarouselSlider.builder(
          itemCount: imageUrls.length,
          itemBuilder: (context, index, realIndex) {
            return CachedNetworkImage(
              imageUrl: imageUrls[index],
              fit: BoxFit.contain,
              width: double.infinity,
              placeholder: (context, url) => const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent)),
              errorWidget: (context, url, error) => const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
            );
          },
          options: CarouselOptions(
            height: 300,
            viewportFraction: 1,
            onPageChanged: (i, _) => setState(() => _currentImageIndex = i),
          ),
        ),
        const SizedBox(height: 15),
        if (imageUrls.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: imageUrls.asMap().entries.map((entry) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: _currentImageIndex == entry.key ? 20 : 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: _currentImageIndex == entry.key ? AppTheme.accent : Colors.grey.shade300,
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildContent() {
    final p = _product!;
    final available = p.stockQuantity != null && p.stockQuantity! > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black, height: 1.3, fontFamily: 'Cairo'),
          ),
          const SizedBox(height: 15),
          
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.descriptionAr,
                maxLines: _isDescriptionExpanded ? null : 3,
                overflow: _isDescriptionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.w500, height: 1.4, fontFamily: 'Cairo'),
              ),
              const SizedBox(height: 5),
              GestureDetector(
                onTap: () => setState(() => _isDescriptionExpanded = !_isDescriptionExpanded),
                child: Text(
                  _isDescriptionExpanded ? "عرض أقل" : "عرض المزيد",
                  style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Cairo'),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          Row(
            children: [
              if (p.brandName != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.brandName!,
                    style: const TextStyle(color: AppTheme.accent, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Cairo'),
                  ),
                ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: available ? Colors.green.withOpacity(0.1) : AppTheme.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  available ? "متوفر" : "نفذت الكمية",
                  style: TextStyle(color: available ? Colors.green : AppTheme.accent, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Cairo'),
                ),
              ),
              const Spacer(),
              Text(
                p.priceFormatted,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.accent, fontFamily: 'Cairo'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernTechnicalSpecs() {
    final attributes = _product!.attributes!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),
          const Row(
            children: [
              Icon(Icons.tune_rounded, color: AppTheme.accent, size: 22),
              SizedBox(width: 10),
              Text(
                'المواصفات التقنية',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87, fontFamily: 'Cairo'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              const double spacing = 12.0;
              final double itemWidth = (constraints.maxWidth - spacing) / 2;
              
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: attributes.entries.toList().asMap().entries.map((entry) {
                  final index = entry.key;
                  final attr = entry.value;
                  final isExpanded = _expandedIndices.contains(index);
                  
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedIndices.remove(index);
                        } else {
                          _expandedIndices.add(index);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      width: isExpanded ? constraints.maxWidth : itemWidth,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isExpanded ? Colors.white : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isExpanded ? AppTheme.accent.withOpacity(0.4) : Colors.grey.shade100,
                          width: 1.5,
                        ),
                        boxShadow: isExpanded ? [
                          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))
                        ] : [],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  attr.key,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isExpanded ? AppTheme.accent : Colors.grey.shade500,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                    fontFamily: 'Cairo'
                                  ),
                                ),
                              ),
                              if (isExpanded)
                                const Icon(Icons.unfold_less_rounded, size: 14, color: AppTheme.accent)
                              else if (attr.value.toString().length > 30)
                                Icon(Icons.unfold_more_rounded, size: 14, color: Colors.grey.shade400),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${attr.value}',
                            maxLines: isExpanded ? null : 2,
                            overflow: isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: isExpanded ? Colors.black : Colors.black87,
                              fontWeight: isExpanded ? FontWeight.w800 : FontWeight.w600,
                              height: 1.4,
                              fontFamily: 'Cairo'
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 10, 20, MediaQuery.of(context).padding.bottom + 15),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -5),
          )
        ],
      ),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFB71C1C).withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    context.read<CartProvider>().add(_product!, _quantity);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تمت إضافة $_quantity من المنتج إلى سلتك',
                          style: const TextStyle(fontFamily: 'Cairo'),
                        ),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        backgroundColor: Colors.black87,
                      ),
                    );
                  },
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(20)),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_shopping_cart_rounded, color: Colors.white, size: 22),
                      SizedBox(width: 12),
                      Text(
                        'إضافة للسلة',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              height: 30,
              color: Colors.white24,
            ),
            Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  _buildQtyIcon(Icons.add, () {
                    setState(() => _quantity++);
                  }),
                  Container(
                    constraints: const BoxConstraints(minWidth: 35),
                    alignment: Alignment.center,
                    child: Text(
                      '$_quantity',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ),
                  _buildQtyIcon(Icons.remove, () {
                    if (_quantity > 1) setState(() => _quantity--);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQtyIcon(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
