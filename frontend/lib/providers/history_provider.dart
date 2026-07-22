import 'package:flutter/material.dart';
import '../models/generated_image.dart';
import '../services/firestore_service.dart';

class HistoryProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  
  bool _isLoading = false;
  String? _errorMessage;
  List<GeneratedImage> _historyItems = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<GeneratedImage> get historyItems => _historyItems;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> fetchHistory(String userId) async {
    _setLoading(true);
    _setError(null);
    try {
      _historyItems = await _firestoreService.getUserHistory(userId);
      _setLoading(false);
    } catch (e) {
      _setLoading(false);
      _setError(e.toString());
    }
  }
}
