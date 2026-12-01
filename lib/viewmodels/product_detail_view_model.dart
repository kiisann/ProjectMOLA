import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import 'base_view_model.dart';

/// Mengelola pengambilan detail satu produk.
class ProductDetailViewModel extends BaseViewModel {
  ProductDetailViewModel(this._repository, {Product? initialProduct})
    : _product = initialProduct;

  final CatalogRepository _repository;
  Product? _product;

  Product? get product => _product;

  Future<void> loadDetail(int productId) => runTask(() async {
    _product = await _repository.fetchProductDetail(productId);
  });
}
