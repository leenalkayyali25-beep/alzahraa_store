import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../core/app_theme.dart';
import '../core/app_utils.dart';
import '../core/preference_service.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/navigation_provider.dart';
import '../services/auth_service.dart';
import '../services/store_service.dart';
import '../widgets/product_card.dart';
import 'category_products_screen.dart';
import 'product_detail_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _store = StoreService();
  final _auth = AuthService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final PageController _heroController = PageController();
  int _currentHeroPage = 0;
  Timer? _heroTimer;

  bool _loading = true;
  bool _isSearching = false;

  List<CategoryModel> _categories = [];
  List<ProductModel> _featured = [];
  List<ProductModel> _newArrivals = [];
  List<ProductModel> _bestSellers = [];
  List<ProductModel> _searchResults = [];

  final int _displayLimit = 6;
  bool _showAllFeatured = false;
  bool _showAllNewArrivals = false;
  bool _showAllBestSellers = false;

  final List<Map<String, dynamic>> _heroSlides = [
    {
      'title': 'كاميرات مراقبة بدقة عالية\nرؤية واضحة ليل ونهار',
      'tag': 'أنظمة المراقبة',
      'image': 'assets/camera11.png',
      'bgColor': const Color(0xFFF5F5F5),
      'textColor': Colors.black87,
      'accentColor': Colors.red,
      'imageWidthFactor': 0.95,
      'imageFit': BoxFit.contain,
    },
    {
      'title': 'راوترات قوية وسريعة\nإنترنت مستقر لكل المنزل',
      'tag': 'الشبكات والاتصال',
      'image': 'assets/router11.png',
      'bgColor': Colors.white,
      'textColor': Colors.black87,
      'accentColor': Colors.red,
      'imageWidthFactor': 0.95,
      'imageFit': BoxFit.contain,
    },
    {
      'title': 'أنظمة حماية ذكية\nأمان كامل لمنزلك وعملك',
      'tag': 'الحماية الذكية',
      'image': 'assets/security.png',
      'bgColor': const Color(0xFFEEEEEE),
      'textColor': Colors.black87,
      'accentColor': Colors.red,
      'imageWidthFactor': 0.95,
      'imageFit': BoxFit.contain,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialData(); // تحميل البيانات الأولية فوراً
    _startHeroTimer();
    _searchFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  // دالة لجلب البيانات المخزنة أولاً ثم تحديثها من الإنترنت
  Future<void> _loadInitialData() async {
    // 1. محاولة جلب البيانات من الذاكرة المحلية (Cache)
    final cachedData = await _store.getCachedHome();
    if (cachedData != null && mounted) {
      setState(() {
        _categories = cachedData.rootCategories;
        _featured = cachedData.featuredProducts;
        _newArrivals = cachedData.newArrivals;
        _bestSellers = cachedData.bestSellers;
        _loading = false; // التوقف عن إظهار علامة التحميل لأننا نملك بيانات
      });
    }

    // 2. طلب البيانات الجديدة من الإنترنت في الخلفية
    _load();
  }

  void _startHeroTimer() {
    _heroTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_heroController.hasClients) {
        int next = _currentHeroPage + 1;
        if (next >= _heroSlides.length) next = 0;
        _heroController.animateToPage(
          next,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _heroController.dispose();
    _heroTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    // إذا لم يكن لدينا بيانات مخزنة، نظهر علامة التحميل
    if (_featured.isEmpty && _categories.isEmpty) {
      setState(() => _loading = true);
    }

    try {
      final data = await _store.getHome();
      if (mounted) {
        setState(() {
          _categories = data.rootCategories;
          _featured = data.featuredProducts;
          _newArrivals = data.newArrivals;
          _bestSellers = data.bestSellers;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && _featured.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في التحميل: $e'), backgroundColor: AppTheme.primary),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _runFilter(String query) {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults.clear();
      });
    } else {
      setState(() {
        _isSearching = true;
        final allAvailable = [..._featured, ..._newArrivals, ..._bestSellers];
        _searchResults = allAvailable.where((product) {
          final name = product.name.toLowerCase();
          return name.contains(query.toLowerCase());
        }).toList();

        final seenIds = <int>{};
        _searchResults.retainWhere((p) => seenIds.add(p.id));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _load,
            color: AppTheme.primary,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(),
                _buildSearchBar(),

                if (_loading && _featured.isEmpty)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                  )
                else if (_isSearching) ...[
                  SliverToBoxAdapter(child: _buildSectionTitle('نتائج البحث (${_searchResults.length})')),
                  if (_searchResults.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 50),
                        child: Center(child: Text('لم يتم العثور على نتائج مطابقة')),
                      ),
                    )
                  else
                    _buildProductGrid(_searchResults),
                ]
                else ...[
                  SliverToBoxAdapter(child: _buildHero()),
                  SliverToBoxAdapter(
                    child: _buildSectionTitle(
                      'تصفح الأقسام',
                      onSeeAll: () {
                        context.read<NavigationProvider>().setIndex(1);
                      },
                    ),
                  ),
                  _buildCategoriesGrid(),

                  if (_featured.isNotEmpty) ...[
                    SliverToBoxAdapter(child: _buildSectionTitle('منتجات مميزة')),
                    _buildProductGrid(_showAllFeatured ? _featured : _featured.take(_displayLimit).toList()),
                    if (!_showAllFeatured && _featured.length > _displayLimit)
                      _buildShowMoreButton(() => setState(() => _showAllFeatured = true)),
                  ],

                  if (_newArrivals.isNotEmpty) ...[
                    SliverToBoxAdapter(child: _buildSectionTitle('وصل حديثاً')),
                    _buildProductGrid(_showAllNewArrivals ? _newArrivals : _newArrivals.take(_displayLimit).toList()),
                    if (!_showAllNewArrivals && _newArrivals.length > _displayLimit)
                      _buildShowMoreButton(() => setState(() => _showAllNewArrivals = true)),
                  ],

                  if (_bestSellers.isNotEmpty) ...[
                    SliverToBoxAdapter(child: _buildSectionTitle('الأكثر مبيعاً')),
                    _buildProductGrid(_showAllBestSellers ? _bestSellers : _bestSellers.take(_displayLimit).toList()),
                    if (!_showAllBestSellers && _bestSellers.length > _displayLimit)
                      _buildShowMoreButton(() => setState(() => _showAllBestSellers = true)),
                  ],
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true, pinned: false, elevation: 0,
      backgroundColor: Colors.white,
      centerTitle: true,
      title: const Text('متجر الزهراء', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 22)),
      actions: [
        FutureBuilder<String?>(
          future: PreferenceService.getToken(),
          builder: (context, snapshot) {
            final isLoggedIn = snapshot.hasData && snapshot.data != null;
            return PopupMenuButton<String>(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                child: const Icon(Icons.person_outline, color: Colors.black87, size: 24),
              ),
              offset: const Offset(0, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              onSelected: (value) async {
                if (value == 'login') {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())).then((_) => setState(() {}));
                } else if (value == 'profile') {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                } else if (value == 'logout') {
                  await _auth.logout();
                  if (mounted) {
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل الخروج بنجاح')));
                  }
                }
              },
              itemBuilder: (context) => [
                if (!isLoggedIn)
                  const PopupMenuItem(
                    value: 'login',
                    child: Row(
                      children: [
                        Icon(Icons.login, color: Colors.green, size: 20),
                        SizedBox(width: 12),
                        Text('تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                else ...[
                  PopupMenuItem(
                    value: 'profile',
                    child: Row(
                      children: [
                        Icon(Icons.edit_note, color: Colors.red[300], size: 20),
                        const SizedBox(width: 12),
                        const Text('تعديل معلوماتي', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                   PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, color:Colors.red[300], size: 20),
                        SizedBox(width: 12),
                        Text('تسجيل الخروج', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSearchBar() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 5),
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextFormField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            textAlign: TextAlign.right,
            onChanged: (value) => _runFilter(value),
            decoration: InputDecoration(
              focusColor:Colors.grey,
              hintText: 'ابحث عن منتج، علامة تجارية...',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              prefixIcon: Icon(Icons.search, color: Colors.grey.shade600, size: 22),
              suffixIcon: (_isSearching || _searchFocusNode.hasFocus)
                  ? IconButton(
                icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                onPressed: () {
                  _searchController.clear();
                  _runFilter("");
                  _searchFocusNode.unfocus();
                },
              )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Column(
      children: [
        SizedBox(
          height: 260,
          child: PageView.builder(
            controller: _heroController,
            onPageChanged: (index) => setState(() => _currentHeroPage = index),
            itemCount: _heroSlides.length,
            itemBuilder: (context, index) {
              final slide = _heroSlides[index];
              return Container(
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 15),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.grey.shade300.withOpacity(0.8),
                      Colors.white.withOpacity(0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              slide['tag'],
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              slide['title'],
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                              ),
                              child: Ink(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.red.shade400, Colors.red.shade700],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'تسوق الآن',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 6,
                        child: Center(
                          child: FractionallySizedBox(
                            widthFactor: slide['imageWidthFactor'] ?? 0.95,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Transform.scale(
                                scale: 1.1,
                                child: Image.asset(
                                  slide['image'],
                                  fit: slide['imageFit'] ?? BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                    Icons.image_not_supported,
                                    size: 80,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_heroSlides.length, (index) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 6,
              width: _currentHeroPage == index ? 18 : 6,
              decoration: BoxDecoration(
                color: _currentHeroPage == index ? Colors.red : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildSectionTitle(String title, {VoidCallback? onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.black)),
          if (onSeeAll != null)
            InkWell(
              onTap: onSeeAll,
              child: const Text('عرض الكل', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoriesGrid() {
    if (_categories.isEmpty) return const SliverToBoxAdapter(child: SizedBox());

    final List<String> preferredNames = [
      '4G', 'Cables & RJ45', 'POE Door Station',
      'اختبار', 'جهاز الحضور والانصراف', 'أجهزة إنذار', 'XVR', 'NVR'
    ];

    List<CategoryModel> displayCategories = [];
    String clean(String s) => s.replaceAll(' ', '').toLowerCase();

    for (var pref in preferredNames) {
      final matches = _categories.where((cat) {
        final catName = clean(cat.displayName);
        final prefName = clean(pref);
        return catName.contains(prefName) && !displayCategories.any((c) => c.id == cat.id);
      }).toList();
      displayCategories.addAll(matches);
    }

    for (var cat in _categories) {
      if (!displayCategories.any((c) => c.id == cat.id)) {
        displayCategories.add(cat);
      }
      if (displayCategories.length >= 8) break;
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 5,
          crossAxisSpacing: 5,
          mainAxisExtent:100,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final cat = displayCategories[i];
            return InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: cat))),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade200, width: 1),
                    ),
                    child: Center(
                      child: Icon(AppUtils.getCategoryIcon(cat.displayName), color: Colors.black87, size: 26),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.displayName,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 10, color: Colors.black87, height: 1.1),
                  ),
                ],
              ),
            );
          },
          childCount: displayCategories.length,
        ),
      ),
    );
  }

  Widget _buildProductGrid(List<ProductModel> list) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, childAspectRatio: 0.68, crossAxisSpacing: 15, mainAxisSpacing: 15,
        ),
        delegate: SliverChildBuilderDelegate(
              (context, i) => ProductCard(
            product: list[i],
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: list[i].slug))),
          ),
          childCount: list.length,
        ),
      ),
    );
  }

  Widget _buildShowMoreButton(VoidCallback onPressed) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: InkWell(
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('عرض المزيد من المنتجات', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                SizedBox(width: 8),
                Icon(Icons.keyboard_arrow_down, color: Colors.black87),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
