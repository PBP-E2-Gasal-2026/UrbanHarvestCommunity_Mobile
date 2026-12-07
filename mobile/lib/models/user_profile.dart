class Merchant {
  final String name;
  final String description;
  final String location;
  final String contact;
  
  final bool showLocation;
  final bool showContact;

  Merchant({
    required this.name,
    required this.description,
    required this.location,
    required this.contact,
    required this.showLocation,
    required this.showContact,
  });

  factory Merchant.fromJson(Map<String, dynamic> json) => Merchant(
    name: json["name"] ?? "",
    description: json["description"] ?? "",
    location: json["location"] ?? "",
    contact: json["contact"] ?? "",
    showLocation: json["show_location"] ?? true,
    showContact: json["show_contact"] ?? false,
  );
}

// Model untuk data JSON dari GET /auth/api/profile/.
class UserProfile {
  final String username;
  final String? photo;
  final String bio;
  final String location;
  final String community;
  final bool isOwner;
  final bool isSeller;
  final Merchant? merchant;

  UserProfile({
    required this.username,
    required this.photo,
    required this.bio,
    required this.location,
    required this.community,
    required this.isOwner,
    required this.isSeller,
    required this.merchant,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    username: json["username"] ?? "",
    photo: json["photo"],
    bio: json["bio"] ?? "",
    location: json["location"] ?? "",
    community: json["community"] ?? "",
    isOwner: json["is_owner"] ?? false,
    isSeller: json["is_seller"] ?? false,
    merchant: json["merchant"] == null
        ? null
        : Merchant.fromJson(json["merchant"]),
  );
}

// Data dari modul Forum
class ProfilePost {
  final String id;
  final String content;
  final String createdAt;

  ProfilePost({
    required this.id,
    required this.content,
    required this.createdAt,
  });

  factory ProfilePost.fromJson(Map<String, dynamic> json) => ProfilePost(
    id: json["id"] ?? "",
    content: json["content"] ?? "",
    createdAt: json["created_at"] ?? "",
  );

  // Tanggal 
  String get dateLabel {
    final date = DateTime.tryParse(createdAt)?.toLocal();
    if (date == null) return "";
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    final day = date.day.toString().padLeft(2, "0");
    return "$day ${months[date.month - 1]} ${date.year}";
  }
}
