class Category {
  final int? id;
  final String name;
  final String slug;
  final int count;

  Category({this.id, required this.name, required this.slug, this.count = 0});

  factory Category.fromJson(Map<String, dynamic> json) =>
      Category(id: json["id"], name: json["name"], slug: json["slug"], count: json["count"] ?? 0);
}

class Review {
  final String buyer;
  final int rating;
  final String comment;
  final String createdAt;

  Review({required this.buyer, required this.rating, required this.comment, required this.createdAt});

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    buyer: json["buyer"] ?? "",
    rating: json["rating"],
    comment: json["comment"] ?? "",
    createdAt: json["created_at"] ?? "",
  );
}

class ProductPhoto {
  final int id;
  final String url;

  ProductPhoto({required this.id, required this.url});

  factory ProductPhoto.fromJson(Map<String, dynamic> json) => ProductPhoto(id: json["id"], url: json["url"]);
}

class Product {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final int price;
  final String unit;
  final int stock;
  final int minOrder;
  final bool isAvailable;
  final Category category;
  final String merchant;
  final String seller;
  final String location;
  final double? latitude;
  final double? longitude;
  final bool isActive;
  final int? categoryId;
  final List<String> gallery;
  final String? harvestedAt;
  final String pickupAddress;
  final String pickupNotes;
  final int soldCount;
  final double? ratingAvg;
  final int ratingCount;
  final List<Review> reviews;
  final List<Product> sellerProducts;
  final List<Product> similarProducts;
  final List<ProductPhoto> images;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.unit,
    required this.stock,
    required this.minOrder,
    required this.isAvailable,
    required this.category,
    required this.merchant,
    this.seller = "",
    required this.location,
    this.latitude,
    this.longitude,
    this.isActive = true,
    this.categoryId,
    this.gallery = const [],
    this.harvestedAt,
    this.pickupAddress = "",
    this.pickupNotes = "",
    this.soldCount = 0,
    this.ratingAvg,
    this.ratingCount = 0,
    this.reviews = const [],
    this.sellerProducts = const [],
    this.similarProducts = const [],
    this.images = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json["id"],
    name: json["name"],
    description: json["description"] ?? "",
    imageUrl: json["image_url"] ?? "",
    price: json["price"],
    unit: json["unit"],
    stock: json["stock"],
    minOrder: json["min_order"] ?? 1,
    isAvailable: json["is_available"] ?? false,
    category: Category.fromJson(json["category"]),
    merchant: json["merchant"] ?? "",
    seller: json["seller"] ?? "",
    location: json["location"] ?? "",
    latitude: (json["latitude"] as num?)?.toDouble(),
    longitude: (json["longitude"] as num?)?.toDouble(),
    isActive: json["is_active"] ?? true,
    categoryId: json["category_id"],
    gallery: json["gallery"] == null ? [] : List<String>.from(json["gallery"]),
    harvestedAt: json["harvested_at"],
    pickupAddress: json["pickup_address"] ?? "",
    pickupNotes: json["pickup_notes"] ?? "",
    soldCount: json["sold_count"] ?? 0,
    ratingAvg: (json["rating_avg"] as num?)?.toDouble(),
    ratingCount: json["rating_count"] ?? 0,
    reviews: json["reviews"] == null ? [] : (json["reviews"] as List).map((e) => Review.fromJson(e)).toList(),
    sellerProducts: json["seller_products"] == null
        ? []
        : (json["seller_products"] as List).map((e) => Product.fromJson(e)).toList(),
    similarProducts: json["similar_products"] == null
        ? []
        : (json["similar_products"] as List).map((e) => Product.fromJson(e)).toList(),
    images: json["images"] == null
        ? []
        : (json["images"] as List).map((e) => ProductPhoto.fromJson(e)).toList(),
  );
}
