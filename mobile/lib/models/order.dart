class OrderItem {
  final int id;
  final int? productId;
  final String productName;
  final int price;
  final int quantity;
  final int subtotal;
  final String pickupLocation;
  final bool canReview;
  final int? reviewRating;
  final String reviewComment;

  OrderItem({
    required this.id,
    this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
    required this.pickupLocation,
    required this.canReview,
    this.reviewRating,
    this.reviewComment = "",
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    id: json["id"],
    productId: json["product_id"],
    productName: json["product_name"],
    price: json["price"],
    quantity: json["quantity"],
    subtotal: json["subtotal"],
    pickupLocation: json["pickup_location"] ?? "",
    canReview: json["can_review"] ?? false,
    reviewRating: json["review"]?["rating"],
    reviewComment: json["review"]?["comment"] ?? "",
  );
}

class Order {
  final int id;
  final String status;
  final String statusLabel;
  final String note;
  final String cancelReason;
  final int total;
  final String createdAt;
  final String buyer;
  final String? seller;
  final List<String> actions;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.note,
    required this.cancelReason,
    required this.total,
    required this.createdAt,
    required this.buyer,
    this.seller,
    required this.actions,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json["id"],
    status: json["status"],
    statusLabel: json["status_label"],
    note: json["note"] ?? "",
    cancelReason: json["cancel_reason"] ?? "",
    total: json["total"],
    createdAt: json["created_at"] ?? "",
    buyer: json["buyer"],
    seller: json["seller"],
    actions: List<String>.from(json["actions"] ?? []),
    items: (json["items"] as List).map((e) => OrderItem.fromJson(e)).toList(),
  );
}
