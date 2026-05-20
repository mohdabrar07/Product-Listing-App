import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/product_model.dart';
import '../state/product_ui_state.dart';

enum SortOrder { none, priceLowToHigh, priceHighToLow }

class ProductViewModel extends ChangeNotifier {
  ProductUiState _uiState = ProductLoading();
  ProductUiState get uiState => _uiState;

  // Master source data
  List<Product> _masterProducts = [];
  List<String> _categories = ['All'];
  List<String> get categories => _categories;

  // Manipulation State Parameters
  String _searchQuery = '';
  String _selectedCategory = 'All';
  SortOrder _selectedSortOrder = SortOrder.none;

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  SortOrder get selectedSortOrder => _selectedSortOrder;

  // Debounce helper for keystrokes
  Timer? _debounceTimer;

  ProductViewModel() {
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    _uiState = ProductLoading();
    notifyListeners();

    try {
      final response = await http.get(Uri.parse('https://fakestoreapi.com/products'));

      if (response.statusCode == 200) {
        final List<dynamic> decodedJson = json.decode(response.body);
        _masterProducts = decodedJson.map((item) => Product.fromJson(item)).toList();
        
        // Extract distinct categories dynamically
        final dynamicCategories = _masterProducts.map((p) => p.category).toSet().toList();
        _categories = ['All', ...dynamicCategories];

        _applyPipeline();
      } else {
        _uiState = ProductError('Server error: HTTP ${response.statusCode}');
        notifyListeners();
      }
    } catch (e) {
      _uiState = ProductError('No Internet Connection. Please check your network.');
      notifyListeners();
    }
  }

  // Setters that trigger data computation
  void setSearchQuery(String query) {
    _searchQuery = query;
    
    // Simple 300ms debounce to avoid recalculating on every single fast keystroke
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _applyPipeline();
    });
  }

  void setCategory(String category) {
    _selectedCategory = category;
    _applyPipeline();
  }

  void setSortOrder(SortOrder order) {
    _selectedSortOrder = order;
    _applyPipeline();
  }

  // The Unified Matrix Data Pipeline
  void _applyPipeline() {
    List<Product> processedList = List.from(_masterProducts);

    // 1. Search Query execution
    if (_searchQuery.isNotEmpty) {
      processedList = processedList
          .where((product) => product.title.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    // 2. Category Filter execution
    if (_selectedCategory != 'All') {
      processedList = processedList.where((product) => product.category == _selectedCategory).toList();
    }

    // 3. Sorting execution
    if (_selectedSortOrder == SortOrder.priceLowToHigh) {
      processedList.sort((a, b) => a.price.compareTo(b.price));
    } else if (_selectedSortOrder == SortOrder.priceHighToLow) {
      processedList.sort((a, b) => b.price.compareTo(a.price));
    }

    _uiState = ProductSuccess(processedList);
    notifyListeners();
  }

  Product? getProductById(int id) {
    try {
      return _masterProducts.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}