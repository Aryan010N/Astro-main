class ExpertReview {
  final String id;
  final String sessionId;
  final String expertId;
  final int rating;
  final String? comment;
  final String authorName;
  final DateTime createdAt;

  const ExpertReview({
    required this.id,
    required this.sessionId,
    required this.expertId,
    required this.rating,
    this.comment,
    required this.authorName,
    required this.createdAt,
  });

  factory ExpertReview.fromJson(Map<String, dynamic> json) {
    return ExpertReview(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String? ?? '',
      expertId: json['expertId'] as String? ?? '',
      rating: json['rating'] as int? ?? 5,
      comment: json['comment'] as String?,
      authorName: json['authorName'] as String? ?? 'Verified Seeker',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
