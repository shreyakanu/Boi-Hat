class OrderItemModel {
  final String bookId;
  final String title;
  final String? bookImage;
  final double price;
  final int quantity;

  const OrderItemModel({
    required this.bookId,
    required this.title,
    this.bookImage,
    required this.price,
    this.quantity = 1,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    String? img;
    final rawImages = json['images'];
    if (rawImages is List && rawImages.isNotEmpty) {
      final first = rawImages.first;
      if (first is String) {
        img = first;
      } else if (first is Map && first['url'] != null) {
        img = first['url'].toString();
      }
    }
    img ??= (json['book_image'] ?? json['bookImage'] ?? json['image_url'])?.toString();

    return OrderItemModel(
      bookId: (json['book_id'] ?? json['bookId'] ?? json['id'] ?? '').toString(),
      title: (json['title_bn'] ?? json['title'] ?? json['title_en'] ?? 'বই-হাট বই').toString(),
      bookImage: img,
      price: OrderModel._toDouble(json['price']),
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toInt() : 1,
    );
  }
}

class CourierParcelModel {
  final String courier;
  final String trackingCode;
  final String status;

  const CourierParcelModel({
    required this.courier,
    required this.trackingCode,
    required this.status,
  });

  factory CourierParcelModel.fromJson(Map<String, dynamic> json) {
    return CourierParcelModel(
      courier: (json['courier'] ?? json['provider'] ?? 'PATHAO').toString().toUpperCase(),
      trackingCode: (json['tracking_code'] ?? json['trackingCode'] ?? json['tracking_id'] ?? '').toString(),
      status: (json['status'] ?? 'BOOKED').toString(),
    );
  }
}

class OrderModel {
  final String id;
  final String orderNumber;
  final String buyerId;
  final String sellerId;
  final String bookId;
  final double price;
  final double deliveryFee;
  final double platformFee;
  final double totalAmount;
  final String paymentMethod;
  final String paymentStatus;
  final String status;
  final String deliveryAddress;
  final String? courierProvider;
  final String? courierTrackingId;
  final CourierParcelModel? courierParcel;
  final List<OrderItemModel> items;
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    this.buyerId = '',
    this.sellerId = '',
    this.bookId = '',
    this.price = 0,
    this.deliveryFee = 0,
    this.platformFee = 0,
    this.totalAmount = 0,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'pending',
    this.status = 'pending',
    this.deliveryAddress = '',
    this.courierProvider,
    this.courierTrackingId,
    this.courierParcel,
    this.items = const [],
    required this.createdAt,
  });

  static double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    final rawOrderNo = (json['order_number'] ?? json['orderNumber'] ?? '').toString();
    final orderNumber = rawOrderNo.isNotEmpty
        ? rawOrderNo
        : (id.length >= 8 ? id.substring(0, 8) : id);

    final List<OrderItemModel> parsedItems = [];
    if (json['items'] is List) {
      for (final item in (json['items'] as List)) {
        if (item is Map<String, dynamic>) {
          parsedItems.add(OrderItemModel.fromJson(item));
        }
      }
    } else if (json['book'] is Map<String, dynamic>) {
      parsedItems.add(OrderItemModel.fromJson(json['book'] as Map<String, dynamic>));
    }

    final courierProvider = (json['courier_provider'] ?? json['courierProvider'])?.toString();
    final courierTrackingId = (json['courier_tracking_id'] ?? json['courierTrackingId'])?.toString();

    CourierParcelModel? parcel;
    if (json['courier_parcel'] is Map<String, dynamic>) {
      parcel = CourierParcelModel.fromJson(json['courier_parcel'] as Map<String, dynamic>);
    } else if (json['courierParcel'] is Map<String, dynamic>) {
      parcel = CourierParcelModel.fromJson(json['courierParcel'] as Map<String, dynamic>);
    } else if (courierProvider != null || courierTrackingId != null) {
      parcel = CourierParcelModel(
        courier: (courierProvider ?? 'PATHAO').toUpperCase(),
        trackingCode: courierTrackingId ?? 'BH-TRK-$orderNumber',
        status: (json['order_status'] ?? json['status'] ?? 'BOOKED').toString(),
      );
    }

    final rawDate = (json['created_at'] ?? json['createdAt'])?.toString();
    return OrderModel(
      id: id,
      orderNumber: orderNumber,
      buyerId: (json['buyer_id'] ?? json['buyerId'] ?? '').toString(),
      sellerId: (json['seller_id'] ?? json['sellerId'] ?? '').toString(),
      bookId: (json['book_id'] ?? json['bookId'] ?? '').toString(),
      price: _toDouble(json['price']),
      deliveryFee: _toDouble(json['delivery_fee'] ?? json['deliveryFee']),
      platformFee: _toDouble(json['platform_fee'] ?? json['platformFee']),
      totalAmount: _toDouble(json['total_amount'] ?? json['totalAmount']),
      paymentMethod: (json['payment_method'] ?? json['paymentMethod'] ?? 'cod').toString(),
      paymentStatus: (json['payment_status'] ?? json['paymentStatus'] ?? 'pending').toString(),
      status: (json['order_status'] ?? json['status'] ?? 'pending').toString(),
      deliveryAddress: (json['delivery_address'] ?? json['deliveryAddress'] ?? '').toString(),
      courierProvider: courierProvider,
      courierTrackingId: courierTrackingId,
      courierParcel: parcel,
      items: parsedItems,
      createdAt: rawDate != null ? (DateTime.tryParse(rawDate) ?? DateTime.now()) : DateTime.now(),
    );
  }
}
