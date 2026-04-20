import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:badges/badges.dart' as badges;
import '../core/app_theme.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/navigation_provider.dart';
import 'home_screen.dart';
import 'categories_screen.dart';
import 'cart_screen.dart';
import 'favorites_screen.dart';
import 'orders_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // مفاتيح للملاحة الخاصة بكل تبويب لضمان بقاء الـ BottomNav ظاهراً
  final List<GlobalKey<NavigatorState>> _navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (context, nav, _) {
        return PopScope(
          canPop: false,
          onPopInvoked: (didPop) async {
            if (didPop) return;
            
            final NavigatorState? currentNavigator = _navigatorKeys[nav.currentIndex].currentState;
            if (currentNavigator != null && currentNavigator.canPop()) {
              currentNavigator.pop();
            } else {
              // إذا لم يكن هناك صفحات للرجوع إليها في التبويب الحالي، يمكن إغلاق التطبيق أو تنفيذ منطق آخر
              // هنا سنسمح بالخروج إذا كنا في الصفحة الرئيسية للتبويب
              if (context.mounted) {
                final bool shouldPop = await _showExitConfirmationDialog(context);
                if (shouldPop) {
                  // إغلاق التطبيق برمجياً إذا لزم الأمر
                  SystemChannels.platform.invokeMethod('SystemNavigator.pop');
                }
              }
            }
          },
          child: Scaffold(
            body: IndexedStack(
              index: nav.currentIndex,
              children: [
                _buildTabNavigator(0, const HomeScreen()),
                _buildTabNavigator(1, const CategoriesScreen()),
                _buildTabNavigator(2, const FavoritesScreen()),
                _buildTabNavigator(3, const CartScreen()),
                _buildTabNavigator(4, const OrdersScreen()),
              ],
            ),
            bottomNavigationBar: _buildModernDockedNav(nav),
          ),
        );
      },
    );
  }

  Future<bool> _showExitConfirmationDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('تنبيه', textAlign: TextAlign.right),
            content: const Text('هل تريد الخروج من التطبيق؟', textAlign: TextAlign.right),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('خروج'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Widget _buildTabNavigator(int index, Widget rootPage) {
    return Navigator(
      key: _navigatorKeys[index],
      onGenerateRoute: (routeSettings) {
        return MaterialPageRoute(
          builder: (context) => rootPage,
        );
      },
    );
  }

  Widget _buildModernDockedNav(NavigationProvider nav) {
    return Container(
      height: 75 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(0, Icons.home_outlined, Icons.home, 'الرئيسية', nav),
              _buildNavItem(1, Icons.category_outlined, Icons.category, 'الأقسام', nav),
              _buildNavItem(2, Icons.favorite_outline, Icons.favorite, 'المفضلة', nav, isFav: true),
              _buildNavItem(3, Icons.shopping_bag_outlined, Icons.shopping_bag, 'السلة', nav, isCart: true),
              _buildNavItem(4, Icons.assignment_outlined, Icons.assignment, 'طلباتي', nav),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label, NavigationProvider nav, {bool isCart = false, bool isFav = false}) {
    final isSelected = nav.currentIndex == index;
    
    return GestureDetector(
      onTap: () {
        if (nav.currentIndex == index) {
          // إذا ضغط المستخدم على نفس التبويب، نرجعه للصفحة الرئيسية للتبويب
          _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
        } else {
          nav.setIndex(index);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 14 : 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accent.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCart)
              _buildCartBadge(isSelected ? activeIcon : icon, isSelected ? AppTheme.accent : Colors.black45)
            else if (isFav)
              _buildFavBadge(isSelected ? activeIcon : icon, isSelected ? AppTheme.accent : Colors.black45)
            else
              Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? AppTheme.accent : Colors.black45,
                size: 24,
              ),
            
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  fontFamily: 'Cairo',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCartBadge(IconData icon, Color color) {
    return Consumer<CartProvider>(
      builder: (_, cart, __) {
        return badges.Badge(
          showBadge: cart.itemCount > 0,
          badgeContent: Text(
            '${cart.itemCount}',
            style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
          ),
          badgeStyle: const badges.BadgeStyle(
            badgeColor: AppTheme.accent,
            padding: EdgeInsets.all(4),
          ),
          child: Icon(icon, color: color, size: 24),
        );
      },
    );
  }

  Widget _buildFavBadge(IconData icon, Color color) {
    return Consumer<FavoritesProvider>(
      builder: (_, fav, __) {
        return badges.Badge(
          showBadge: fav.count > 0,
          badgeContent: Text(
            '${fav.count}',
            style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
          ),
          badgeStyle: const badges.BadgeStyle(
            badgeColor: AppTheme.accent,
            padding: EdgeInsets.all(4),
          ),
          child: Icon(icon, color: color, size: 24),
        );
      },
    );
  }
}
