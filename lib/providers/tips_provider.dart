import 'package:flutter/material.dart';
import '../models/tip_model.dart';
import '../services/firestore_service.dart';

class TipsProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<Tip> _allTips = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  // Getters
  List<Tip> get allTips => List.unmodifiable(_allTips);
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  // Filtered view for the UI
  List<Tip> get filteredTips {
    return _allTips.where((tip) {
      final matchesCategory =
          _selectedCategory == 'All' || tip.category == _selectedCategory;
      final matchesSearch =
          _searchQuery.isEmpty ||
          tip.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          tip.description.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  // Get favorite tips
  List<Tip> get favoriteTips {
    return _allTips.where((tip) => tip.isFavorite).toList();
  }

  // Get tips by category
  List<Tip> getTipsByCategory(String category) {
    if (category == 'All') return _allTips;
    return _allTips.where((tip) => tip.category == category).toList();
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Set error
  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  // Initialize tips (load from Firestore)
  Future<void> initializeTips() async {
    try {
      _setLoading(true);
      _setError(null);

      // Always load fallback tips first to ensure content is available
      _loadFallbackTips();

      // Then try to load from Firestore and update if successful
      try {
        List<Tip> tips = await _firestoreService.getAllTips();
        if (tips.isNotEmpty) {
          _allTips = tips;
          notifyListeners();
        }
      } catch (firestoreError) {
        // Keep fallback tips if Firestore fails
        print('Firestore failed, using fallback tips: $firestoreError');
      }
    } catch (e) {
      _setError('Failed to load tips: $e');
      // Ensure fallback tips are loaded even if there's an error
      if (_allTips.isEmpty) {
        _loadFallbackTips();
      }
    } finally {
      _setLoading(false);
    }
  }

  // Load tips from Firestore
  Future<void> loadTips() async {
    try {
      _setLoading(true);
      _setError(null);

      List<Tip> tips = await _firestoreService.getAllTips();
      _allTips = tips;
      notifyListeners();
    } catch (e) {
      _setError('Failed to load tips: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load tips by category from Firestore
  Future<void> loadTipsByCategory(String category) async {
    try {
      _setLoading(true);
      _setError(null);

      List<Tip> tips;
      if (category == 'All') {
        tips = await _firestoreService.getAllTips();
      } else {
        tips = await _firestoreService.getTipsByCategory(category);
      }

      _allTips = tips;
      notifyListeners();
    } catch (e) {
      _setError('Failed to load tips by category: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Refresh tips
  Future<void> refreshTips() async {
    await loadTips();
  }

  // Actions
  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setCategory(String value) {
    _selectedCategory = value;
    notifyListeners();
  }

  void toggleFavorite(String tipId) {
    final idx = _allTips.indexWhere((t) => t.id == tipId);
    if (idx == -1) return;

    _allTips[idx] = _allTips[idx].copyWith(
      isFavorite: !_allTips[idx].isFavorite,
    );
    notifyListeners();
  }

  // Clear search and filters
  void clearSearchAndFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    notifyListeners();
  }

  // Add new tip (admin function)
  Future<void> addTip(Tip tip) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestoreService.addTip(tip);
      _allTips.add(tip);
      notifyListeners();
    } catch (e) {
      _setError('Failed to add tip: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load fallback tips when Firestore is not available
  void _loadFallbackTips() {
    _allTips = [
      Tip(
        id: 't1',
        title: 'Avoid walking alone at night',
        description:
            'Stick to well-lit, busy streets and let someone know your route.',
        category: 'Travel Safety',
        createdAt: DateTime.now(),
      ),
      Tip(
        id: 't2',
        title: 'Share your trip with a trusted contact',
        description:
            'Before commuting, share your ETA and route with a friend/family.',
        category: 'Personal Safety',
        createdAt: DateTime.now(),
      ),
      Tip(
        id: 't3',
        title: 'Use strong, unique passwords',
        description:
            'Use a password manager and enable two-factor authentication.',
        category: 'Online Safety',
        createdAt: DateTime.now(),
      ),
      Tip(
        id: 't4',
        title: 'Know local hotlines',
        description: 'Save emergency and support hotlines in your contacts.',
        category: 'Emergency Handling',
        createdAt: DateTime.now(),
      ),
      Tip(
        id: 't5',
        title: 'Trust your instincts',
        description:
            'If something feels off, remove yourself from the situation.',
        category: 'Personal Safety',
        createdAt: DateTime.now(),
      ),
    ];
    notifyListeners();
  }

  // Initialize default tips in Firestore (call once)
  Future<void> initializeDefaultTips() async {
    try {
      await _firestoreService.initializeDefaultTips();
    } catch (e) {
      print('Failed to initialize default tips: $e');
    }
  }

  // Get tips count by category
  Map<String, int> get tipCountsByCategory {
    Map<String, int> counts = {};
    for (String category in kTipCategories) {
      if (category == 'All') {
        counts[category] = _allTips.length;
      } else {
        counts[category] = _allTips
            .where((tip) => tip.category == category)
            .length;
      }
    }
    return counts;
  }
}
