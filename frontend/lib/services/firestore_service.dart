import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/generated_image.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> saveGeneratedImage(String userId, GeneratedImage image) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('history')
        .doc(image.id)
        .set(image.toMap());
  }

  Stream<List<GeneratedImage>> getUserHistoryStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('history')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GeneratedImage.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> deleteHistoryItem(String userId, String docId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('history')
        .doc(docId)
        .delete();
  }

  Future<void> clearUserHistory(String userId) async {
    final batch = _db.batch();
    final historySnapshot = await _db
        .collection('users')
        .doc(userId)
        .collection('history')
        .get();
        
    for (var doc in historySnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<List<GeneratedImage>> getUserFavoritesStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GeneratedImage.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> toggleFavorite(String userId, GeneratedImage image, bool isFavorited) async {
    final historyRef = _db.collection('users').doc(userId).collection('history').doc(image.id);
    final favRef = _db.collection('users').doc(userId).collection('favorites').doc(image.id);

    final batch = _db.batch();

    if (isFavorited) {
      batch.update(historyRef, {'isFavorite': false});
      batch.delete(favRef);
    } else {
      batch.update(historyRef, {'isFavorite': true});
      final favImage = GeneratedImage(
        id: image.id,
        prompt: image.prompt,
        generatedImageUrl: image.generatedImageUrl,
        sketchImageUrl: image.sketchImageUrl,
        createdAt: image.createdAt,
        isFavorite: true,
        userId: image.userId,
        username: image.username,
        profileImageUrl: image.profileImageUrl,
      );
      batch.set(favRef, favImage.toMap());
    }

    await batch.commit();
  }

  Future<void> toggleGalleryFavorite(String userId, GeneratedImage image, bool isFavorited) async {
    final favRef = _db.collection('users').doc(userId).collection('favorites').doc(image.id);
    if (isFavorited) {
      await favRef.delete();
    } else {
      final favImage = GeneratedImage(
        id: image.id,
        prompt: image.prompt,
        generatedImageUrl: image.generatedImageUrl,
        sketchImageUrl: image.sketchImageUrl,
        createdAt: image.createdAt,
        isFavorite: true,
        userId: image.userId,
        username: image.username,
        profileImageUrl: image.profileImageUrl,
        likesCount: image.likesCount,
      );
      await favRef.set(favImage.toMap(), SetOptions(merge: true));
    }
  }

  Future<bool> checkIfFavorite(String docId, String userId) async {
    try {
      final favSnapshot = await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(docId)
          .get();
      return favSnapshot.exists;
    } catch (e) {
      return false;
    }
  }
  Future<List<GeneratedImage>> getUserHistory(String userId) async {
    final snapshot = await _db
        .collection('users')
        .doc(userId)
        .collection('history')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => GeneratedImage.fromMap(doc.data(), doc.id)).toList();
  }

  Future<List<GeneratedImage>> getUserFavorites(String userId) async {
    final snapshot = await _db
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => GeneratedImage.fromMap(doc.data(), doc.id)).toList();
  }

  Stream<List<GeneratedImage>> getPublicGalleryStream() {
    return _db
        .collection('public_gallery')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final List<GeneratedImage> images = [];
      for (var doc in snapshot.docs) {
        try {
          images.add(GeneratedImage.fromMap(doc.data(), doc.id));
        } catch (e) {
          // Skip invalid documents instead of crashing the stream
          print('Error parsing gallery document ${doc.id}: $e');
        }
      }
      return images;
    });
  }

  Future<void> publishToGallery(GeneratedImage image) async {
    await _db
        .collection('public_gallery')
        .doc(image.id)
        .set(image.toMap());
  }

  Future<void> togglePublicGalleryLike(String docId, String userId) async {
    final docRef = _db.collection('public_gallery').doc(docId);
    final likeRef = docRef.collection('likes').doc(userId);
    
    await _db.runTransaction((transaction) async {
      final docSnapshot = await transaction.get(docRef);
      if (!docSnapshot.exists) return;
      
      final likeSnapshot = await transaction.get(likeRef);
      final currentLikes = docSnapshot.data()?['likesCount'] ?? 0;
      
      if (likeSnapshot.exists) {
        // Unlike
        transaction.delete(likeRef);
        transaction.update(docRef, {'likesCount': currentLikes > 0 ? currentLikes - 1 : 0});
      } else {
        // Like
        transaction.set(likeRef, {'timestamp': FieldValue.serverTimestamp()});
        transaction.update(docRef, {'likesCount': currentLikes + 1});
      }
    });
  }

  Future<bool> checkIfLiked(String docId, String userId) async {
    try {
      final likeSnapshot = await _db
          .collection('public_gallery')
          .doc(docId)
          .collection('likes')
          .doc(userId)
          .get();
      return likeSnapshot.exists;
    } catch (e) {
      return false;
    }
  }

  Future<void> updateUserProfile(String userId, {String? username, String? bio, String? profileImageUrl}) async {
    final docRef = _db.collection('users').doc(userId);
    final data = <String, dynamic>{};
    if (username != null) data['username'] = username;
    if (bio != null) data['bio'] = bio;
    if (profileImageUrl != null) data['profileImageUrl'] = profileImageUrl;
    
    await docRef.set(data, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot> getUserProfileStream(String userId) {
    return _db.collection('users').doc(userId).snapshots();
  }

  Future<void> deleteUserAccount(String userId) async {
    await clearUserHistory(userId);
    
    final favSnapshot = await _db.collection('users').doc(userId).collection('favorites').get();
    final batch = _db.batch();
    for (var doc in favSnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    await _db.collection('users').doc(userId).delete();
  }
  Future<void> deleteFromPublicGallery(String docId) async {
    final docRef = _db.collection('public_gallery').doc(docId);
    
    // Delete all likes from subcollection
    final likesSnapshot = await docRef.collection('likes').get();
    final batch = _db.batch();
    for (var doc in likesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    
    // Delete the document itself
    batch.delete(docRef);
    
    await batch.commit();
  }
}
