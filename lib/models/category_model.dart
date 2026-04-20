import '../core/api_client.dart';

class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final int sortOrder;
  final String? image;
  final int activeProductsCount;
  final List<CategoryModel> children;

  CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.sortOrder,
    this.image,
    this.activeProductsCount = 0,
    this.children = const [],
  });

  String get displayName => name;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final childrenList = json['children'] as List<dynamic>?;

    String? imgPath = json['image'] as String?;
    
    // Base URL for images - Hidden for security
    final String imageBaseUrl = ApiConfig.baseUrl.replaceAll('/api/v1', '');

    if (imgPath != null && imgPath.isNotEmpty && !imgPath.startsWith('http')) {
      imgPath = '$imageBaseUrl/$imgPath';
    }

    return CategoryModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      sortOrder: int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
      image: imgPath,
      activeProductsCount: int.tryParse(json['active_products_count']?.toString() ?? '0') ?? 0,
      children: childrenList?.map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)).toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'sort_order': sortOrder,
      'image': image,
      'active_products_count': activeProductsCount,
      'children': children.map((e) => e.toJson()).toList(),
    };
  }
}
