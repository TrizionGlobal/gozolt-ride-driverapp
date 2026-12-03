class DriverReviewItem {
  final String id;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final String reviewerName;

  const DriverReviewItem({
    required this.id,
    required this.rating,
    this.comment,
    required this.createdAt,
    required this.reviewerName,
  });

  factory DriverReviewItem.fromJson(Map<String, dynamic> json) {
    return DriverReviewItem(
      id: json['id'] as String? ?? '',
      rating: json['rating'] as int? ?? 5,
      comment: json['comment'] as String?,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt'] as String) 
          : DateTime.now(),
      reviewerName: json['reviewerName'] as String? ?? 'Passenger',
    );
  }
}

class DriverRatingsResponse {
  final double averageRating;
  final int totalReviews;
  final List<DriverReviewItem> reviews;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  const DriverRatingsResponse({
    required this.averageRating,
    required this.totalReviews,
    required this.reviews,
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  DriverRatingsResponse copyWith({
    double? averageRating,
    int? totalReviews,
    List<DriverReviewItem>? reviews,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return DriverRatingsResponse(
      averageRating: averageRating ?? this.averageRating,
      totalReviews: totalReviews ?? this.totalReviews,
      reviews: reviews ?? this.reviews,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  factory DriverRatingsResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['reviews'] as List?) ?? [];
    final parsedReviews = list
        .map((item) => DriverReviewItem.fromJson(item as Map<String, dynamic>))
        .toList();
    final total = json['totalReviews'] as int? ?? parsedReviews.length;
    final page = json['page'] as int? ?? 1;
    final limit = json['limit'] as int? ?? 30;
    return DriverRatingsResponse(
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 5.0,
      totalReviews: total,
      reviews: parsedReviews,
      page: page,
      hasMore: json['hasMore'] as bool? ?? ((page - 1) * limit + parsedReviews.length < total),
    );
  }
}
