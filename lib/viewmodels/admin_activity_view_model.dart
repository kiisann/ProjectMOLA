import '../core/network/api_exception.dart';
import '../models/activity_history.dart';
import '../models/admin_notification.dart';
import '../repositories/admin_repository.dart';
import 'base_view_model.dart';

/// Mengelola tab Aktivitas Admin: daftar notifikasi dan riwayat aktivitas
/// beserta pagination masing-masing dan sinkronisasi otomatis saat data toko
/// berubah.
class AdminActivityViewModel extends BaseViewModel {
  AdminActivityViewModel(this._repository)
    : _seenProductsVersion = _repository.productsVersion,
      _seenCategoriesVersion = _repository.categoriesVersion {
    _repository.addListener(_onAdminDataChanged);
  }

  final AdminRepository _repository;

  int _seenProductsVersion;
  int _seenCategoriesVersion;
  int _notificationsSeq = 0;
  int _historiesSeq = 0;

  List<AdminNotification> _notifications = const [];
  List<ActivityHistory> _histories = const [];
  bool? _notificationFilter;
  bool _isLoadingNotifications = false;
  bool _isLoadingHistories = false;
  String? _notificationsError;
  String? _historiesError;

  int _notificationsPage = 1;
  bool _hasMoreNotifications = false;
  bool _isLoadingMoreNotifications = false;
  String? _loadMoreNotificationsError;

  int _historiesPage = 1;
  bool _hasMoreHistories = false;
  bool _isLoadingMoreHistories = false;
  String? _loadMoreHistoriesError;

  List<AdminNotification> get notifications => _notifications;
  List<ActivityHistory> get histories => _histories;
  bool? get notificationFilter => _notificationFilter;
  bool get isLoadingNotifications => _isLoadingNotifications;
  bool get isLoadingHistories => _isLoadingHistories;
  String? get notificationsError => _notificationsError;
  String? get historiesError => _historiesError;

  bool get hasMoreNotifications => _hasMoreNotifications;
  bool get isLoadingMoreNotifications => _isLoadingMoreNotifications;
  String? get loadMoreNotificationsError => _loadMoreNotificationsError;

  bool get hasMoreHistories => _hasMoreHistories;
  bool get isLoadingMoreHistories => _isLoadingMoreHistories;
  String? get loadMoreHistoriesError => _loadMoreHistoriesError;

  Future<void> init() => refresh();

  Future<void> refresh() => Future.wait([loadNotifications(), loadHistories()]);

  void _onAdminDataChanged() {
    final productsChanged = _repository.productsVersion != _seenProductsVersion;
    final categoriesChanged =
        _repository.categoriesVersion != _seenCategoriesVersion;
    if (!productsChanged && !categoriesChanged) return;

    _seenProductsVersion = _repository.productsVersion;
    _seenCategoriesVersion = _repository.categoriesVersion;
    refresh();
  }

  Future<void> setNotificationFilter(bool? isRead) {
    if (_notificationFilter == isRead) return Future.value();
    _notificationFilter = isRead;
    _notifications = const [];
    _notificationsPage = 1;
    _hasMoreNotifications = false;
    _isLoadingMoreNotifications = false;
    _notificationsError = null;
    _loadMoreNotificationsError = null;
    notifyListeners();
    return loadNotifications();
  }

  Future<void> loadNotifications() async {
    final seq = ++_notificationsSeq;
    final filter = _notificationFilter;
    _isLoadingNotifications = true;
    _isLoadingMoreNotifications = false;
    _notificationsError = null;
    _loadMoreNotificationsError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchNotifications(
        isRead: filter,
        page: 1,
      );
      if (seq != _notificationsSeq) return;
      _notifications = result.items;
      _notificationsPage = result.currentPage;
      _hasMoreNotifications = result.hasNextPage;
    } on ApiException catch (error) {
      if (seq != _notificationsSeq) return;
      _notificationsError = error.message;
    } catch (_) {
      if (seq != _notificationsSeq) return;
      _notificationsError = 'Gagal memuat notifikasi.';
    } finally {
      if (seq == _notificationsSeq) {
        _isLoadingNotifications = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreNotifications() async {
    if (!_hasMoreNotifications ||
        _isLoadingNotifications ||
        _isLoadingMoreNotifications) {
      return;
    }
    final seq = _notificationsSeq;
    final filter = _notificationFilter;
    _isLoadingMoreNotifications = true;
    _loadMoreNotificationsError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchNotifications(
        isRead: filter,
        page: _notificationsPage + 1,
      );
      if (seq != _notificationsSeq || filter != _notificationFilter) return;
      _notifications = _appendUnique(_notifications, result.items, (n) => n.id);
      _notificationsPage = result.currentPage;
      _hasMoreNotifications = result.hasNextPage;
    } on ApiException catch (error) {
      if (seq != _notificationsSeq) return;
      _loadMoreNotificationsError = error.message;
    } catch (_) {
      if (seq != _notificationsSeq) return;
      _loadMoreNotificationsError = 'Gagal memuat notifikasi berikutnya.';
    } finally {
      if (seq == _notificationsSeq) {
        _isLoadingMoreNotifications = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadHistories() async {
    final seq = ++_historiesSeq;
    _isLoadingHistories = true;
    _isLoadingMoreHistories = false;
    _historiesError = null;
    _loadMoreHistoriesError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchHistories(page: 1);
      if (seq != _historiesSeq) return;
      _histories = result.items;
      _historiesPage = result.currentPage;
      _hasMoreHistories = result.hasNextPage;
    } on ApiException catch (error) {
      if (seq != _historiesSeq) return;
      _historiesError = error.message;
    } catch (_) {
      if (seq != _historiesSeq) return;
      _historiesError = 'Gagal memuat riwayat aktivitas.';
    } finally {
      if (seq == _historiesSeq) {
        _isLoadingHistories = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreHistories() async {
    if (!_hasMoreHistories || _isLoadingHistories || _isLoadingMoreHistories) {
      return;
    }
    final seq = _historiesSeq;
    _isLoadingMoreHistories = true;
    _loadMoreHistoriesError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchHistories(page: _historiesPage + 1);
      if (seq != _historiesSeq) return;
      _histories = _appendUnique(_histories, result.items, (h) => h.id);
      _historiesPage = result.currentPage;
      _hasMoreHistories = result.hasNextPage;
    } on ApiException catch (error) {
      if (seq != _historiesSeq) return;
      _loadMoreHistoriesError = error.message;
    } catch (_) {
      if (seq != _historiesSeq) return;
      _loadMoreHistoriesError = 'Gagal memuat riwayat berikutnya.';
    } finally {
      if (seq == _historiesSeq) {
        _isLoadingMoreHistories = false;
        notifyListeners();
      }
    }
  }

  List<T> _appendUnique<T>(
    List<T> existing,
    List<T> incoming,
    String Function(T item) idOf,
  ) {
    final seenIds = <String>{
      for (final item in existing)
        if (idOf(item).isNotEmpty) idOf(item),
    };
    return [
      ...existing,
      for (final item in incoming)
        if (idOf(item).isEmpty || seenIds.add(idOf(item))) item,
    ];
  }

  @override
  void dispose() {
    _repository.removeListener(_onAdminDataChanged);
    super.dispose();
  }
}
