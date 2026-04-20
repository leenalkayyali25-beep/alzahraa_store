import 'category_model.dart';
import '../core/api_client.dart';

class ProductModel {
  final int id;
  final String name;
  final String productNumber;
  final String slug;
  final String descriptionAr;
  final String? shortDescriptionAr;
  final double priceRetail;
  final String priceFormatted;
  final String? imageUrl;
  final bool isFeatured;
  final bool isNewArrival;
  final bool isBestSeller;

  final String? descriptionEn;
  final String? shortDescriptionEn;
  final double? compareAtPrice;
  final int? stockQuantity;
  final String? warrantyInfo;
  final CategoryModel? category;
  final Map<String, dynamic>? brand;
  final List<String>? images;

  final String? brandName;
  final Map<String, dynamic>? attributes;

  ProductModel({
    required this.id,
    required this.name,
    required this.productNumber,
    required this.slug,
    required this.descriptionAr,
    this.shortDescriptionAr,
    required this.priceRetail,
    required this.priceFormatted,
    this.imageUrl,
    this.isFeatured = false,
    this.isNewArrival = false,
    this.isBestSeller = false,
    this.descriptionEn,
    this.shortDescriptionEn,
    this.compareAtPrice,
    this.stockQuantity,
    this.warrantyInfo,
    this.category,
    this.brand,
    this.images,
    this.brandName,
    this.attributes,
  });

  String get displayDescription =>
      shortDescriptionAr?.isNotEmpty == true ? shortDescriptionAr! : descriptionAr;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'sku': productNumber,
    'slug': slug,
    'description': descriptionAr,
    'short_description': shortDescriptionAr,
    'retail_price': priceRetail,
    'image_url': imageUrl,
    'is_featured': isFeatured,
    'is_new': isNewArrival,
    'is_bestseller': isBestSeller,
    'name_en': descriptionEn,
    'stock_quantity': stockQuantity,
    'images_list': images,
    'attributes': attributes,
    'brand_name': brandName,
    'category': category?.toJson(),
  };

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final imagesData = json['images'] as List<dynamic>?;
    final cachedImages = json['images_list'] as List<dynamic>?;
    
    String? mainImage;
    List<String> allImages = [];

    // Base URL for images - Hidden for security
    final String imageBaseUrl = ApiConfig.baseUrl.replaceAll('/api/v1', '');

    if (cachedImages != null) {
      allImages = cachedImages.map((e) => e.toString()).toList();
      mainImage = json['image_url'];
    } else if (json.containsKey('image_url') && json['image_url'] != null) {
      mainImage = json['image_url'];
      allImages = [mainImage!];
    } else if (imagesData != null && imagesData.isNotEmpty) {
      for (var img in imagesData) {
        if (img is Map<String, dynamic>) {
          final imgUrl = img['image'] as String?;
          if (imgUrl != null) {
            final fullUrl = imgUrl.startsWith('http')
                ? imgUrl
                : '$imageBaseUrl/$imgUrl';
            allImages.add(fullUrl);
            if (img['is_primary'] == true || img['is_primary'] == 1 || mainImage == null) {
              mainImage = fullUrl;
            }
          }
        }
      }
    }

    return ProductModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      productNumber: json['sku']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      descriptionAr: json['description']?.toString() ?? json['name']?.toString() ?? '',
      shortDescriptionAr: json['short_description']?.toString(),
      priceRetail: double.tryParse(json['retail_price']?.toString() ?? '0') ?? 0.0,
      priceFormatted: '${json['retail_price'] ?? '0'} \$',
      imageUrl: mainImage,
      isFeatured: json['is_featured'] == true || json['is_featured'] == 1,
      isNewArrival: json['is_new'] == true || json['is_new'] == 1,
      isBestSeller: json['is_bestseller'] == true || json['is_bestseller'] == 1,
      descriptionEn: json['name_en']?.toString(),
      stockQuantity: int.tryParse(json['stock_quantity']?.toString() ?? '0'),
      category: json['category'] != null && json['category'] is Map<String, dynamic>
          ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      brand: json['brand'] is Map<String, dynamic> ? json['brand'] : null,
      brandName: json['brand_name'] ?? (json['brand'] != null ? json['brand']['name']?.toString() : null),
      attributes: json['attributes'] is Map<String, dynamic> ? json['attributes'] : null,
      images: allImages,
    );
  }
}
