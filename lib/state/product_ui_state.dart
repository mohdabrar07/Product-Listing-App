import '../models/product_model.dart';

sealed class ProductUiState {}

class ProductLoading extends ProductUiState {}

class ProductError extends ProductUiState {
  final String message;
  ProductError(this.message);
}

class ProductSuccess extends ProductUiState {
  final List<Product> products;
  ProductSuccess(this.products);
}