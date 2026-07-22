import 'package:cloud_firestore/cloud_firestore.dart';

class GeneratedImage {
  final String id;
  final String prompt;
  final String generatedImageUrl;
  final String sketchImageUrl;
  final DateTime createdAt;
  final bool isFavorite;
  final bool isPublic;
  final String? userId;
  final String? username;
  final String? profileImageUrl;
  final int likesCount;

  GeneratedImage({
    required this.id,
    required this.prompt,
    required this.generatedImageUrl,
    required this.sketchImageUrl,
    required this.createdAt,
    this.isFavorite = false,
    this.isPublic = false,
    this.userId,
    this.username,
    this.profileImageUrl,
    this.likesCount = 0,
  });

  factory GeneratedImage.fromMap(Map<String, dynamic> data, String documentId) {
    DateTime parsedDate = DateTime.now();
    try {
      final createdAt = data['createdAt'];
      if (createdAt != null) {
        if (createdAt is Timestamp) {
          parsedDate = createdAt.toDate();
        } else if (createdAt is String) {
          parsedDate = DateTime.tryParse(createdAt) ?? DateTime.now();
        } else if (createdAt is int) {
          parsedDate = DateTime.fromMillisecondsSinceEpoch(createdAt);
        } else if (createdAt is Map) {
          final seconds = createdAt['_seconds'] ?? createdAt['seconds'];
          if (seconds != null) {
            parsedDate = DateTime.fromMillisecondsSinceEpoch((seconds as num).toInt() * 1000);
          }
        }
      }
    } catch (_) {
      // Fallback to now
    }

    return GeneratedImage(
      id: documentId,
      prompt: data['prompt']?.toString() ?? 'No prompt',
      generatedImageUrl: data['generatedImageUrl']?.toString() ?? '',
      sketchImageUrl: data['sketchImageUrl']?.toString() ?? '',
      createdAt: parsedDate,
      isFavorite: data['isFavorite'] == true,
      isPublic: data['isPublic'] == true,
      userId: data['userId']?.toString(),
      username: data['username']?.toString() ?? 'Anonymous',
      profileImageUrl: data['profileImageUrl']?.toString(),
      likesCount: data['likesCount'] is int 
          ? data['likesCount'] 
          : int.tryParse(data['likesCount']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'prompt': prompt,
      'generatedImageUrl': generatedImageUrl,
      'sketchImageUrl': sketchImageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'isFavorite': isFavorite,
      'isPublic': isPublic,
      if (userId != null) 'userId': userId,
      if (username != null) 'username': username,
      if (profileImageUrl != null) 'profileImageUrl': profileImageUrl,
      'likesCount': likesCount,
    };
  }
}
