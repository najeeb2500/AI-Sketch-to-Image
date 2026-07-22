import 'dart:async';
import 'package:flutter/material.dart';
import '../models/generated_image.dart';
import '../services/firestore_service.dart';

class GalleryProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  StreamSubscription? _gallerySubscription;
  
  bool _isLoading = true;
  String? _errorMessage;
  List<GeneratedImage> _publicImages = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<GeneratedImage> get publicImages => _publicImages;

  GalleryProvider() {
    _initStream();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _initStream() {
    _setLoading(true);
    _setError(null);
    try {
      _gallerySubscription = _firestoreService.getPublicGalleryStream().listen(
        (images) {
          _publicImages = images;
          _isLoading = false;
          notifyListeners();
        },
        onError: (error) {
          _isLoading = false;
          _setError(error.toString());
        },
      );
    } catch (e) {
      _isLoading = false;
      _setError(e.toString());
    }
  }

  Future<void> toggleLike(String docId, String userId) async {
    try {
      await _firestoreService.togglePublicGalleryLike(docId, userId);
    } catch (e) {
      _setError(e.toString());
    }
  }

  @override
  void dispose() {
    _gallerySubscription?.cancel();
    super.dispose();
  }
}
