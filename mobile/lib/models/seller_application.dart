class SellerApplication {
  final int id;
  final String applicant; 
  final String email; 
  final String status; 
  final String adminNote;
  final String createdAt;

  SellerApplication({
    required this.id,
    required this.applicant,
    required this.email,
    required this.status,
    required this.adminNote,
    required this.createdAt,
  });

  factory SellerApplication.fromJson(Map<String, dynamic> json) =>
      SellerApplication(
        id: json["id"],
        applicant: json["applicant"] ?? "",
        email: json["email"] ?? "",
        status: json["status"] ?? "pending",
        adminNote: json["admin_note"] ?? "",
        createdAt: json["created_at"] ?? "",
      );

  // Tanggal 
  String get createdLabel {
    final date = DateTime.tryParse(createdAt)?.toLocal();
    if (date == null) return "-";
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
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(date.day)} ${months[date.month - 1]} ${date.year}, "
        "${twoDigits(date.hour)}:${twoDigits(date.minute)}";
  }

  // Status 
  String get statusLabel {
    if (status == "approved") return "Disetujui";
    if (status == "rejected") return "Ditolak";
    return "Menunggu";
  }
}
