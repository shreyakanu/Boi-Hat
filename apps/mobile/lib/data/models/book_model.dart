class CategoryModel {
  final String id;
  final String nameBn;
  final String? nameEn;
  final String? slug;
  final List<CategoryModel> children;

  const CategoryModel({
    required this.id,
    required this.nameBn,
    this.nameEn,
    this.slug,
    this.children = const [],
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children'];
    return CategoryModel(
      id: (json['id'] ?? '').toString(),
      nameBn: (json['name_bn'] ?? json['nameBn'] ?? json['name'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['nameEn'])?.toString(),
      slug: json['slug']?.toString(),
      children: rawChildren is List
          ? rawChildren
              .whereType<Map<String, dynamic>>()
              .map(CategoryModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class AuthorModel {
  final String id;
  final String nameBn;
  final String? nameEn;

  const AuthorModel({
    required this.id,
    required this.nameBn,
    this.nameEn,
  });

  factory AuthorModel.fromJson(Map<String, dynamic> json) {
    return AuthorModel(
      id: (json['id'] ?? '').toString(),
      nameBn: (json['name_bn'] ?? json['nameBn'] ?? json['name'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['nameEn'])?.toString(),
    );
  }
}

class ShopModel {
  final String id;
  final String name;
  final String? slug;

  const ShopModel({
    required this.id,
    required this.name,
    this.slug,
  });

  factory ShopModel.fromJson(Map<String, dynamic> json) {
    return ShopModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['shop_name'] ?? '').toString(),
      slug: json['slug']?.toString(),
    );
  }
}

class BookImageModel {
  final String url;

  const BookImageModel({required this.url});

  factory BookImageModel.fromJson(dynamic json) {
    if (json is String) return BookImageModel(url: json);
    if (json is Map && json['url'] != null) {
      return BookImageModel(url: json['url'].toString());
    }
    return const BookImageModel(url: '');
  }
}

class BookModel {
  final String id;
  final String titleBn;
  final String? titleEn;
  final String description;
  final double price;
  final double? originalPrice;
  final String condition;
  final String status;
  final int stockCount;
  final bool isRare;
  final String sellerId;
  final String? categoryId;
  final AuthorModel? author;
  final ShopModel? shop;
  final List<BookImageModel> images;

  const BookModel({
    required this.id,
    required this.titleBn,
    this.titleEn,
    this.description = '',
    required this.price,
    this.originalPrice,
    this.condition = 'good',
    this.status = 'active',
    this.stockCount = 1,
    this.isRare = false,
    this.sellerId = '',
    this.categoryId,
    this.author,
    this.shop,
    this.images = const [],
  });

  String get primaryImageUrl =>
      images.isNotEmpty && images.first.url.isNotEmpty
          ? images.first.url
          : 'https://placehold.co/400x560/f1f5f9/64748b?text=Boi-Hat';

  static double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static int _toInt(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  factory BookModel.fromJson(Map<String, dynamic> json) {
    final List<BookImageModel> parsedImages = [];
    final rawImages = json['images'];
    if (rawImages is List) {
      for (final item in rawImages) {
        final img = BookImageModel.fromJson(item);
        if (img.url.isNotEmpty) parsedImages.add(img);
      }
    }

    AuthorModel? author;
    final rawAuthor = json['author'];
    if (rawAuthor is Map<String, dynamic>) {
      author = AuthorModel.fromJson(rawAuthor);
    } else if (json['author_name'] is String && (json['author_name'] as String).trim().isNotEmpty) {
      author = AuthorModel(id: '', nameBn: (json['author_name'] as String).trim());
    }

    ShopModel? shop;
    if (json['shop'] is Map<String, dynamic>) {
      shop = ShopModel.fromJson(json['shop'] as Map<String, dynamic>);
    }

    final rawOrig = json['original_price'] ?? json['originalPrice'];
    return BookModel(
      id: (json['id'] ?? '').toString(),
      titleBn: (json['title_bn'] ?? json['titleBn'] ?? json['title'] ?? '').toString(),
      titleEn: (json['title_en'] ?? json['titleEn'])?.toString(),
      description: (json['description'] ?? '').toString(),
      price: _toDouble(json['price']),
      originalPrice: rawOrig != null ? _toDouble(rawOrig) : null,
      condition: (json['condition'] ?? 'good').toString(),
      status: (json['status'] ?? 'active').toString(),
      stockCount: _toInt(json['stock_count'] ?? json['stockCount'], 1),
      isRare: json['is_rare'] == true || json['isRare'] == true,
      sellerId: (json['seller_id'] ?? json['sellerId'] ?? '').toString(),
      categoryId: (json['category_id'] ?? json['categoryId'])?.toString(),
      author: author,
      shop: shop,
      images: parsedImages,
    );
  }
}
