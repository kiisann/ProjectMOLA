import '../models/activity_history.dart';
import '../models/admin_notification.dart';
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
  int _totalProducts = 0;
  int _totalCategories = 0;
  int _unreadNotifications = 0;
  List<Product> _lowStockProducts = const [];
  List<ActivityHistory> _recentHistories = const [];

  bool get hasLoaded => _hasLoaded;
  int get totalProducts => _totalProducts;
  int get totalCategories => _totalCategories;
  int get unreadNotifications => _unreadNotifications;
  List<Product> get lowStockProducts => _lowStockProducts;
  int get lowStockCount => _lowStockProducts.length;
  int get outOfStockCount =>
      _lowStockProducts.where((p) => p.stock <= 0).length;
  List<ActivityHistory> get recentHistories => _recentHistories;

  Future<void> load() async {
    await runTask(_fetchDashboard);
    if (_needsReload) {
      _needsReload = false;
      await load();
    }
  }

  Future<void> refresh() => load();

  void _onAdminDataChanged() {
    if (_repository.productsVersion == _seenProductsVersion &&
        _repository.categoriesVersion == _seenCategoriesVersion) {
      return;
    }
    _seenProductsVersion = _repository.productsVersion;
    _seenCategoriesVersion = _repository.categoriesVersion;
    if (isLoading) {
      _needsReload = true;
    } else {
      refresh();
    }
  }

  Future<void> _fetchDashboard() async {
    _seenProductsVersion = _repository.productsVersion;
    _seenCategoriesVersion = _repository.categoriesVersion;

    final productsFuture = _repository.fetchAllProducts();
    final categoriesFuture = _repository.fetchCategories(page: 1);
    final notificationsFuture = _safeFetch(
      () => _repository.fetchNotifications(isRead: false, page: 1),
    );
    final historiesFuture = _safeFetch(
      () => _repository.fetchHistories(page: 1),
    );

    final results = await Future.wait([
      productsFuture,
      categoriesFuture,
      notificationsFuture,
      historiesFuture,
    ]);

    final productResult = results[0] as PagedResult<Product>;
    final categoryResult = results[1] as PagedResult<Category>;
    final notificationResult = results[2] as PagedResult<AdminNotification>?;
    final historyResult = results[3] as PagedResult<ActivityHistory>?;

    _totalProducts = productResult.pagination?.total ?? productResult.items.length;
    _totalCategories =
        categoryResult.pagination?.total ?? categoryResult.items.length;
    _lowStockProducts =
        productResult.items.where((product) => product.stock <= 5).toList()
          ..sort((a, b) => a.stock.compareTo(b.stock));
    _unreadNotifications =
        notificationResult?.pagination?.total ??
        notificationResult?.items.length ??
        0;
    _recentHistories =
        historyResult?.items.take(5).toList() ?? const <ActivityHistory>[];
    _hasLoaded = true;
  }

  Future<T?> _safeFetch<T>(Future<T> Function() task) async {
    try {
      return await task();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _repository.removeListener(_onAdminDataChanged);
    super.dispose();
  }
}
