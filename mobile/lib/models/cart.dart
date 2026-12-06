import "product.dart";

class CartItem {
  final int id;
  final int quantity;
  final bool selected;
  final int subtotal;
  final int sellerId;
  final String seller;
  final Product product;

  CartItem({
    required this.id,
    required this.quantity,
    required this.selected,
    required this.subtotal,
    required this.sellerId,
    required this.seller,
    required this.product,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    id: json["id"],
    quantity: json["quantity"],
    selected: json["selected"],
    subtotal: json["subtotal"],
    sellerId: json["seller_id"],
    seller: json["seller"] ?? "",
    product: Product.fromJson(json["product"]),
  );
}

class Cart {
  final List<CartItem> items;
  final int total;
  final int selectedCount;
  final int count;

  Cart({required this.items, required this.total, required this.selectedCount, required this.count});

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
    items: (json["items"] as List).map((e) => CartItem.fromJson(e)).toList(),
    total: json["total"],
    selectedCount: json["selected_count"],
    count: json["count"],
  );
}
