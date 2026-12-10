import '../core/network/api_exception.dart';
import '../models/category.dart';
import '../repositories/admin_repository.dart';
import '../repositories/catalog_repository.dart';
import 'base_view_model.dart';

/// Mengelola daftar kategori admin beserta pagination dan hapus kategori.
class AdminCategoriesViewModel extends BaseViewModel {
  AdminCategoriesViewModel(this._repository);

  final AdminRepository _repository;

  List<Category> _categories = const [];
  int _currentPage = 1;
  bool _hasNextPage = false;
  bool _isLoadingMore = false;
  String? _loadMoreError;

  List<Category> get categories => _categories;
  bool get hasNextPage => _hasNextPage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;

  Future<void> init() => refresh();

  Future<void> refresh() => runTask(() async {
    final result = await _repository.fetchCategories(page: 1);
    _applyFirstPage(result);
  });

  Future<void> loadMore() async {
    if (!_hasNextPage || isLoading || _isLoadingMore) return;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchCategories(page: _currentPage + 1);
      _categories = [..._categories, ...result.items];
      _currentPage = result.currentPage;
      _hasNextPage = result.hasNextPage;
    } on ApiException catch (error) {
      _loadMoreError = error.message;
    } catch (_) {
      _loadMoreError = 'Gagal memuat kategori berikutnya.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<bool> deleteCategory(int id) => runTask(() async {
    await _repository.deleteCategory(id);
    _categories = _categories.where((category) => category.id != id).toList();
  });

  void _applyFirstPage(PagedResult<Category> result) {
    _categories = result.items;
    _currentPage = result.currentPage;
    _hasNextPage = result.hasNextPage;
    _loadMoreError = null;
  }
}

/// Mengelola form tambah dan edit kategori agar error validasi tetap
/// terisolasi.
class AdminCategoryFormViewModel extends BaseViewModel {
  AdminCategoryFormViewModel(this._repository);

  final AdminRepository _repository;

  Future<bool> save({
    int? categoryId,
    required String name,
    required String slug,
    String? description,
    required bool isActive,
  }) => runTask(() async {
    final trimmedName = name.trim();
    final effectiveSlug = slug.trim().isEmpty
        ? AdminRepository.slugify(trimmedName)
        : slug.trim();
    final trimmedDesc = description?.trim();
    final normalizedDesc = (trimmedDesc == null || trimmedDesc.isEmpty)
        ? null
        : trimmedDesc;

    if (categoryId == null) {
      await _repository.createCategory(
        name: trimmedName,
        slug: effectiveSlug,
        description: normalizedDesc,
        isActive: isActive,
      );
    } else {
      await _repository.updateCategory(
        categoryId,
        name: trimmedName,
        slug: effectiveSlug,
        description: normalizedDesc,
        isActive: isActive,
      );
    }
  });
}
