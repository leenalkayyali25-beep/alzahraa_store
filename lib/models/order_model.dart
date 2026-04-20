import '../core/api_client.dart';
import 'product_model.dart';

class OrderModel {
  final int id;
  final String orderNumber;
  final String status;
  final String statusHex;
  final double total;
  final String totalFormatted;
  final double subtotal;
  final double shippingCost;
  final String currency;
  final DateTime createdAt;
  final List<OrderItem>? items;

  OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.statusHex,
    required this.total,
    required this.totalFormatted,
    required this.subtotal,
    required this.shippingCost,
    required this.currency,
    required this.createdAt,
    this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = json['created_at'] != null 
          ? DateTime.parse(json['created_at'].toString()) 
          : DateTime.now();
    } catch (e) {
      parsedDate = DateTime.now();
    }

    final statusMap = {
      'pending': {'name': 'قيد الانتظار', 'color': '#f59e0b'},
      'processing': {'name': 'قيد المعالجة', 'color': '#3b82f6'},
      'shipped': {'name': 'تم الشحن', 'color': '#8b5cf6'},
      'delivered': {'name': 'تم التسليم', 'color': '#10b981'},
      'cancelled': {'name': 'ملغي', 'color': '#ef4444'},
    };

    final rawStatus = json['status']?.toString() ?? 'pending';
    final statusInfo = statusMap[rawStatus] ?? {'name': rawStatus, 'color': '#71717a'};

    final String curr = json['currency']?.toString() ?? 'SYP';

    return OrderModel(
      id: json['id'] ?? 0,
      orderNumber: json['order_number']?.toString() ?? json['id']?.toString() ?? '0',
      status: json['status_name']?.toString() ?? statusInfo['name']!,
      statusHex: json['status_color']?.toString() ?? statusInfo['color']!,
      total: _toDouble(json['total']),
      totalFormatted: json['total_formatted']?.toString() ?? '${json['total'] ?? 0} $curr',
      subtotal: _toDouble(json['subtotal']),
      shippingCost: _toDouble(json['shipping_cost']),
      currency: curr,
      createdAt: parsedDate,
      items: json['items'] != null && json['items'] is List
          ? (json['items'] as List)
              .whereType<Map<String, dynamic>>()
              .map((i) => OrderItem.fromJson(i))
              .toList()
          : null,
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

class OrderItem {
  final int id;
  final int productId;
  final String productName;
  final String? productThumb;
  final int quantity;
  final double price;
  final String priceFormatted;

  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    this.productThumb,
    required this.quantity,
    required this.price,
    required this.priceFormatted,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    String? thumb;
    
    // Base URL for images - Hidden for security
    final String imageBaseUrl = ApiConfig.baseUrl.replaceAll('/api/v1', '');

    if (json['product'] != null && json['product']['images'] is List && (json['product']['images'] as List).isNotEmpty) {
      final firstImage = json['product']['images'][0];
      final imagePath = firstImage['image']?.toString();
      if (imagePath != null) {
        thumb = imagePath.startsWith('http') ? imagePath : '$imageBaseUrl/$imagePath';
      }
    }

    return OrderItem(
      id: json['id'] ?? 0,
      productId: json['product_id'] ?? 0,
      productName: json['product_name']?.toString() ?? 'منتج',
      productThumb: thumb ?? json['product_thumbnail']?.toString(),
      quantity: _toInt(json['qty'] ?? json['quantity']),
      price: _toDouble(json['unit_price'] ?? json['price']),
      priceFormatted: json['price_formatted']?.toString() ?? '${json['unit_price'] ?? json['price'] ?? 0} SYP',
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic value) {
    if (value == null) return 1;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 1;
    return 1;
  }
}
