import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/generated_image.dart';
import '../services/api_service.dart';
import '../services/cloudinary_service.dart';
import '../services/firestore_service.dart';

class ImageGenerationProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final FirestoreService _firestoreService = FirestoreService();
  
  bool _isLoading = false;
  String? _errorMessage;
  String? _currentGeneratedImageBase64;
  String? _currentSketchBase64;
  String? _currentPrompt;
  String? _currentGeneratedImageUrl;
  String? _currentSketchImageUrl;
  String? _currentDocumentId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get currentGeneratedImageBase64 => _currentGeneratedImageBase64;
  String? get currentSketchBase64 => _currentSketchBase64;
  String? get currentPrompt => _currentPrompt;
  String? get currentGeneratedImageUrl => _currentGeneratedImageUrl;
  String? get currentSketchImageUrl => _currentSketchImageUrl;
  String? get currentDocumentId => _currentDocumentId;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void resetState() {
    _currentGeneratedImageBase64 = null;
    _currentSketchBase64 = null;
    _currentPrompt = null;
    _currentGeneratedImageUrl = null;
    _currentSketchImageUrl = null;
    _currentDocumentId = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> generateImage({
    required String sketchBase64,
    required String prompt,
    required String userId,
    String? negativePrompt,
  }) async {
    _setLoading(true);
    _setError(null);
    _currentGeneratedImageBase64 = null;
    _currentGeneratedImageUrl = null;
    _currentSketchImageUrl = null;
    _currentDocumentId = null;
    _currentSketchBase64 = sketchBase64;
    _currentPrompt = prompt;

    try {
      // Call AI generation API
      final generatedBase64 = await _apiService.generateImage(
        sketchBase64: sketchBase64,
        prompt: prompt,
        negativePrompt: negativePrompt,
      );

      if (generatedBase64 == null) {
        throw Exception("Failed to receive image from AI.");
      }

      // Store base64 strings directly in state
      _currentGeneratedImageBase64 = generatedBase64;

      // Upload BOTH to Cloudinary
      String parsedBase64 = generatedBase64;
      if (parsedBase64.contains(',')) {
        parsedBase64 = parsedBase64.split(',').last;
      }
      
      // Upload generated image
      final uploadedGenUrl = await _cloudinaryService.uploadBase64Image(parsedBase64);
      // Upload sketch image
      final uploadedSketchUrl = await _cloudinaryService.uploadBase64Image(sketchBase64);

      if (uploadedGenUrl != null && uploadedSketchUrl != null) {
        _currentGeneratedImageUrl = uploadedGenUrl;
        _currentSketchImageUrl = uploadedSketchUrl;
        
        // Save to Firestore
        final docId = const Uuid().v4();
        _currentDocumentId = docId;

        final newImage = GeneratedImage(
          id: docId,
          prompt: prompt,
          generatedImageUrl: uploadedGenUrl,
          sketchImageUrl: uploadedSketchUrl,
          createdAt: DateTime.now(),
          isFavorite: false,
        );

        await _firestoreService.saveGeneratedImage(userId, newImage);
      }

      notifyListeners();
      _setLoading(false);
      return true;
      
    } catch (e) {
      _setLoading(false);
      _setError(e.toString());
      return false;
    }
  }
}
