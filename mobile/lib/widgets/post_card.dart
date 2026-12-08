import "package:material_ui/material_ui.dart";

import "../models/post.dart";
import "market_theme.dart";


// Bahasa Indonesia
String waktuLalu(String? iso) {
  final date = DateTime.tryParse(iso ?? "");
  if (date == null) return "";
  final seconds = DateTime.now().difference(date).inSeconds;
  if (seconds < 60) return "baru saja";
  const units = [
    (31536000, "tahun"),
    (2592000, "bulan"),
    (604800, "minggu"),
    (86400, "hari"),
    (3600, "jam"),
    (60, "menit"),
  ];
  for (final (size, name) in units) {
    if (seconds >= size) return "${seconds ~/ size} $name yang lalu";
  }
  return "baru saja";
}

Future<bool> konfirmasiHapus(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => Theme(
      data: marketTheme,
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Hapus",
              style: TextStyle(color: MarketColors.danger),
            ),
          ),
        ],
      ),
    ),
  );
  return yes == true;
}

class UserAvatar extends StatelessWidget {
  final String name;
  final double size;

  const UserAvatar({super.key, required this.name, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: MarketColors.brand.withValues(alpha: 0.22),
      ),
      child: Text(
        name.isEmpty ? "?" : name[0].toUpperCase(),
        style: TextStyle(
          color: Colors.black, //Perlu dicek lagi
          fontWeight: FontWeight.w600,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  final Post post;
  final bool isOwner;
  final bool expanded;
  final VoidCallback? onTap;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const PostCard({
    super.key,
    required this.post,
    required this.isOwner,
    required this.onLike,
    required this.onComment,
    this.expanded = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final likeColor = post.liked ? MarketColors.danger : MarketColors.muted;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(name: post.creator),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: post.creator,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      " . ${waktuLalu(post.createdAt)}${post.isEdited ? " . diedit" : ""}",
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: MarketColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isOwner)
                          PopupMenuButton<String>(
                            tooltip: "Opsi postingan",
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.more_horiz,
                              color: MarketColors.muted,
                            ),
                            onSelected: (value) {
                              if (value == "edit") onEdit?.call();
                              if (value == "delete") onDelete?.call();
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: "edit", child: Text("Edit")),
                              PopupMenuItem(
                                value: "delete",
                                child: Text(
                                  "Hapus",
                                  style: TextStyle(color: MarketColors.danger),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        post.content,
                        maxLines: expanded ? null : 8,
                        overflow: expanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: MarketColors.body,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _action(
                          icon: post.liked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          label: "${post.likeCount}",
                          color: likeColor,
                          onTap: onLike,
                        ),
                        _action(
                          icon: Icons.chat_bubble_outline,
                          label: "${post.commentCount}",
                          color: MarketColors.muted,
                          onTap: onComment,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
