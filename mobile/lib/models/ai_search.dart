/// Model untuk modul AI Search (`/llm-search/`).
///
/// Bentuk data mengikuti `SearchJob` dan hasil `SearchService.run` di sisi API.
class AiSearchStatus {
  static const pending = "pending";
  static const processing = "processing";
  static const succeeded = "succeeded";
  static const needsClarification = "needs_clarification";
  static const failed = "failed";

  static const terminal = {succeeded, needsClarification, failed};

  static bool isTerminal(String status) => terminal.contains(status);
}

/// Job yang baru dibuat oleh `POST /llm-search/api/jobs/` (HTTP 202).
class AiSearchJob {
  final String id;
  final String status;
  final String statusUrl;

  AiSearchJob({required this.id, required this.status, required this.statusUrl});

  factory AiSearchJob.fromJson(Map<String, dynamic> json) => AiSearchJob(
    id: json["id"].toString(),
    status: json["status"] ?? AiSearchStatus.pending,
    statusUrl: json["status_url"] ?? "/llm-search/api/jobs/${json["id"]}/",
  );
}

/// Filter yang ditafsirkan AI dari prompt (`SearchFilters.to_dict`).
class AiSearchFilters {
  final String keyword;
  final List<String> categories;
  final String location;
  final int? minPrice;
  final int? maxPrice;
  final bool inStock;
  final String sort;

  AiSearchFilters({
    this.keyword = "",
    this.categories = const [],
    this.location = "",
    this.minPrice,
    this.maxPrice,
    this.inStock = false,
    this.sort = "",
  });

  factory AiSearchFilters.fromJson(Map<String, dynamic>? json) {
    if (json == null) return AiSearchFilters();
    return AiSearchFilters(
      keyword: json["keyword"] ?? "",
      categories: (json["categories"] as List? ?? []).map((e) => e.toString()).toList(),
      location: json["location"] ?? "",
      minPrice: (json["min_price"] as num?)?.toInt(),
      maxPrice: (json["max_price"] as num?)?.toInt(),
      inStock: json["in_stock"] == true,
      sort: json["sort"] ?? "",
    );
  }
}

/// Kartu produk hasil pencarian (`ProductCard.to_dict`).
class AiProduct {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final int price;
  final String unit;
  final int stock;
  final String categoryName;
  final String location;
  final bool isAvailable;

  AiProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.unit,
    required this.stock,
    required this.categoryName,
    required this.location,
    required this.isAvailable,
  });

  factory AiProduct.fromJson(Map<String, dynamic> json) => AiProduct(
    id: json["id"],
    name: json["name"] ?? "",
    description: json["description"] ?? "",
    imageUrl: json["image_url"] ?? "",
    price: (json["price"] as num? ?? 0).toInt(),
    unit: json["unit"] ?? "",
    stock: (json["stock"] as num? ?? 0).toInt(),
    categoryName: (json["category"] as Map?)?["name"] ?? "",
    location: json["location"] ?? "",
    isAvailable: json["is_available"] == true,
  );
}

/// Status job dari `GET /llm-search/api/jobs/<id>/`.
class AiSearchResult {
  final String id;
  final String status;
  final String errorCode;
  final String explanation;
  final AiSearchFilters filters;
  final List<AiProduct> products;
  final bool degraded;

  AiSearchResult({
    required this.id,
    required this.status,
    this.errorCode = "",
    this.explanation = "",
    required this.filters,
    this.products = const [],
    this.degraded = false,
  });

  bool get isDone => AiSearchStatus.isTerminal(status);
  bool get isFailed => status == AiSearchStatus.failed;

  factory AiSearchResult.fromJson(Map<String, dynamic> json) => AiSearchResult(
    id: json["id"].toString(),
    status: json["status"] ?? AiSearchStatus.pending,
    errorCode: json["error_code"] ?? "",
    explanation: json["explanation"] ?? "",
    filters: AiSearchFilters.fromJson(json["filters"] as Map<String, dynamic>?),
    products: (json["products"] as List? ?? [])
        .map((e) => AiProduct.fromJson(e as Map<String, dynamic>))
        .toList(),
    degraded: json["degraded"] == true,
  );
}
