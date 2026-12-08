class Comment {
  final String id;
  final String creator;
  final String content;
  final String createdAt;

  Comment({
    required this.id,
    required this.creator,
    required this.content,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
    id: json["id"],
    creator: json["creator"],
    content: json["content"],
    createdAt: json["created_at"],
  );
}

class Post {
  final String id;
  final String creator;
  final String content;
  final String createdAt;
  final String updatedAt;
  final bool isEdited;
  final int likeCount;
  final int commentCount;
  final bool liked;
  final List<Comment> comments;

  Post({
    required this.id,
    required this.creator,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    required this.isEdited,
    required this.likeCount,
    required this.commentCount,
    required this.liked,
    this.comments = const [],
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    id: json["id"],
    creator: json["creator"],
    content: json["content"],
    createdAt: json["created_at"],
    updatedAt: json["updated_at"],
    isEdited: json["is_edited"] ?? false,
    likeCount: json["like_count"] ?? 0,
    commentCount: json["comment_count"] ?? 0,
    liked: json["liked"] ?? false,
    comments: (json["comments"] as List? ?? [])
        .map((c) => Comment.fromJson(c))
        .toList(),
  );

  Post copyWith({bool? liked, int? likeCount, int? commentCount}) => Post(
    id: id,
    creator: creator,
    content: content,
    createdAt: createdAt,
    updatedAt: updatedAt,
    isEdited: isEdited,
    likeCount: likeCount ?? this.likeCount,
    commentCount: commentCount ?? this.commentCount,
    liked: liked ?? this.liked,
    comments: comments,
  );
}
