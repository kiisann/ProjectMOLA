import '../core/network/api_client.dart';
import '../core/network/api_response.dart';

/// Pemanggilan endpoint keranjang belanja. Hanya mengirim request; pengolahan
/// data dilakukan di `CartRepository`.
class CartService {
  CartService(this._api);

  final ApiClient _api;

  Future<ApiResponse> fetchCart() => _api.get('/cart');

  Future<ApiResponse> addItem({
    required int productId,
    required int quantity,
  }) => _api.post(
    '/cart/items',
    data: {'product_id': productId, 'quantity': quantity},
  );

  Future<ApiResponse> updateItem(int itemId, {required int quantity}) =>
      _api.put('/cart/items/$itemId', data: {'quantity': quantity});

  Future<ApiResponse> removeItem(int itemId) =>
      _api.delete('/cart/items/$itemId');

  Future<ApiResponse> clearCart() => _api.delete('/cart');
}
