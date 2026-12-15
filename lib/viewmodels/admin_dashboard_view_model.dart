import '../core/network/api_exception.dart';
import '../models/activity_history.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../repositories/admin_repository.dart';
import '../repositories/catalog_repository.dart';
import 'base_view_model.dart';

/// Mengelola data ringkasan untuk Dashboard Admin.
class AdminDashboardViewModel extends BaseViewModel {
  AdminDashboardViewModel(this._repository)
    : _seenProductsVersion = _repository.productsVersion,
      _seenCategoriesVersion = _repository.categoriesVersion {
    _repository.addListener(_onAdminDataChanged);
  }

  final AdminRepository _repository;

  int _seenProductsVersion;
  int _seenCategoriesVersion;
  bool _needsReload = false;

  bool _hasLoaded = false;
  bool _hasLoadedNotifications = false;
  bool _hasLoadedHistories = false;
  int _totalProducts = 0;
  int _totalCategories = 0;
  int _unreadNotifications = 0;
  List<Category> _categories = const [];
  List<Product> _lowStockProducts = const [];
  List<ActivityHistory> _recentHistories = const [];
  String? _notificationsError;
  String? _historiesError;

  bool get hasLoaded => _hasLoaded;
  bool get hasLoadedNotifications => _hasLoadedNotifications;
  bool get hasLoadedHistories => _hasLoadedHistories;
  int get totalProducts => _totalProducts;
  int get totalCategories => _totalCategories;
  int get unreadNotifications => _unreadNotifications;
  List<Category> get categories => _categories;
  List<Product> get lowStockProducts => _lowStockProducts;
  int get lowStockCount => _lowStockProducts.length;
  int get outOfStockCount =>
      _lowStockProducts.where((p) => p.stock <= 0).length;
  List<ActivityHistory> get recentHistories => _recentHistories;
  String? get notificationsError => _notificationsError;
  String? get historiesError => _historiesError;

  Future<void> load() async {
    await runTask(_fetchDashboard);
    if (_needsReload) {
      _needsReload = false;
      await load();
    }
  }

  Future<void> refresh() => load();

  void _onAdminDataChanged() {
    final productsChanged = _repository.productsVersion != _seenProductsVersion;
    final categoriesChanged =
        _repository.categoriesVersion != _seenCategoriesVersion;
    if (!productsChanged && !categoriesChanged) return;

    _seenProductsVersion = _repository.productsVersion;
    _seenCategoriesVersion = _repository.categoriesVersion;
    if (isLoading) {
      _needsReload = true;
      return;
    }

    if (!productsChanged && categoriesChanged) {
      _refreshCategoriesOnly();
    } else {
      refresh();
    }
  }

  Future<void> _refreshCategoriesOnly() async {
    await runTask(() async {
      _seenCategoriesVersion = _repository.categoriesVersion;
      final results = await Future.wait([
        _repository.fetchAllCategories(),
        _fetchHistoriesSection(),
      ]);
      final categoryResult = results[0] as PagedResult<Category>;
      _categories = categoryResult.items;
      _totalCategories =
          categoryResult.pagination?.total ?? categoryResult.items.length;
    });
    if (_needsReload) {
      _needsReload = false;
      await load();
    }
  }

  Future<void> _fetchDashboard() async {
    _seenProductsVersion = _repository.productsVersion;
    _seenCategoriesVersion = _repository.categoriesVersion;

    final results = await Future.wait([
      _repository.fetchAllProducts(),
      _repository.fetchAllCategories(),
      _fetchNotificationsSection(),
      _fetchHistoriesSection(),
    ]);

    final productResult = results[0] as PagedResult<Product>;
    final categoryResult = results[1] as PagedResult<Category>;

    _totalProducts = productResult.pagination?.total ?? productResult.items.length;
    _categories = categoryResult.items;
    _totalCategories =
        categoryResult.pagination?.total ?? categoryResult.items.length;
    _lowStockProducts =
        productResult.items
            .where((product) => product.isActive && product.stock <= 5)
            .toList()
          ..sort((a, b) => a.stock.compareTo(b.stock));
    _hasLoaded = true;
  }

  Future<void> _fetchNotificationsSection() async {
    try {
      final result = await _repository.fetchNotifications(
        isRead: false,
        page: 1,
      );
      _unreadNotifications = result.pagination?.total ?? result.items.length;
      _hasLoadedNotifications = true;
      _notificationsError = null;
    } on ApiException catch (error) {
      _notificationsError = error.message;
    } catch (_) {
      _notificationsError = 'Gagal memuat notifikasi.';
    }
  }

  Future<void> _fetchHistoriesSection() async {
    try {
      final result = await _repository.fetchHistories(page: 1);
      _recentHistories = result.items.take(5).toList();
      _hasLoadedHistories = true;
      _historiesError = null;
    } on ApiException catch (error) {
      _historiesError = error.message;
    } catch (_) {
      _historiesError = 'Gagal memuat riwayat aktivitas.';
    }
  }

  @override
  void dispose() {
    _repository.removeListener(_onAdminDataChanged);
    super.dispose();
  }
}
