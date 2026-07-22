import 'package:flutter/material.dart';
import '../models/generated_image.dart';
import '../services/firestore_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  
  bool _isLoading = false;
  String? _errorMessage;
  List<GeneratedImage> _favoriteImages = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<GeneratedImage> get favoriteImages => _favoriteImages;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> fetchFavorites(String userId) async {
    _setLoading(true);
    _setError(null);
    try {
      _favoriteImages = await _firestoreService.getUserFavorites(userId);
      _setLoading(false);
    } catch (e) {
      _setLoading(false);
      _setError(e.toString());
    }
  }

  Future<void> toggleFavorite(String userId, GeneratedImage image) async {
    try {
      bool isFavorited = _favoriteImages.any((img) => img.id == image.id);
      
      // Optimistic UI update
      if (isFavorited) {
        _favoriteImages.removeWhere((img) => img.id == image.id);
      } else {
        _favoriteImages.insert(0, image);
      }
      notifyListeners();

      await _firestoreService.toggleFavorite(userId, image, isFavorited);
      
    } catch (e) {
      // Revert optimistic update if error
      fetchFavorites(userId);
      _setError(e.toString());
    }
  }

  bool isFavorite(String imageId) {
    return _favoriteImages.any((img) => img.id == imageId);
  }
}
