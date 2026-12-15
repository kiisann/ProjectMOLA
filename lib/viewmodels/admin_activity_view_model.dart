import '../core/network/api_exception.dart';
import '../models/activity_history.dart';
import '../models/admin_notification.dart';
import '../repositories/admin_repository.dart';
import 'base_view_model.dart';

/// Mengelola tab Aktivitas Admin: daftar notifikasi dan riwayat aktivitas
/// beserta pagination masing-masing.
class AdminActivityViewModel extends BaseViewModel {
  AdminActivityViewModel(this._repository);

  final AdminRepository _repository;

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

  Future<void> setNotificationFilter(bool? isRead) {
    if (_notificationFilter == isRead) return Future.value();
    _notificationFilter = isRead;
    notifyListeners();
    return loadNotifications();
  }

  Future<void> loadNotifications() async {
    _isLoadingNotifications = true;
    _notificationsError = null;
    _loadMoreNotificationsError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchNotifications(
        isRead: _notificationFilter,
        page: 1,
      );
      _notifications = result.items;
      _notificationsPage = result.currentPage;
      _hasMoreNotifications = result.hasNextPage;
    } on ApiException catch (error) {
      _notificationsError = error.message;
    } catch (_) {
      _notificationsError = 'Gagal memuat notifikasi.';
    } finally {
      _isLoadingNotifications = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreNotifications() async {
    if (!_hasMoreNotifications ||
        _isLoadingNotifications ||
        _isLoadingMoreNotifications) {
      return;
    }
    _isLoadingMoreNotifications = true;
    _loadMoreNotificationsError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchNotifications(
        isRead: _notificationFilter,
        page: _notificationsPage + 1,
      );
      _notifications = [..._notifications, ...result.items];
      _notificationsPage = result.currentPage;
      _hasMoreNotifications = result.hasNextPage;
    } on ApiException catch (error) {
      _loadMoreNotificationsError = error.message;
    } catch (_) {
      _loadMoreNotificationsError = 'Gagal memuat notifikasi berikutnya.';
    } finally {
      _isLoadingMoreNotifications = false;
      notifyListeners();
    }
  }

  Future<void> loadHistories() async {
    _isLoadingHistories = true;
    _historiesError = null;
    _loadMoreHistoriesError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchHistories(page: 1);
      _histories = result.items;
      _historiesPage = result.currentPage;
      _hasMoreHistories = result.hasNextPage;
    } on ApiException catch (error) {
      _historiesError = error.message;
    } catch (_) {
      _historiesError = 'Gagal memuat riwayat aktivitas.';
    } finally {
      _isLoadingHistories = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreHistories() async {
    if (!_hasMoreHistories || _isLoadingHistories || _isLoadingMoreHistories) {
      return;
    }
    _isLoadingMoreHistories = true;
    _loadMoreHistoriesError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchHistories(page: _historiesPage + 1);
      _histories = [..._histories, ...result.items];
      _historiesPage = result.currentPage;
      _hasMoreHistories = result.hasNextPage;
    } on ApiException catch (error) {
      _loadMoreHistoriesError = error.message;
    } catch (_) {
      _loadMoreHistoriesError = 'Gagal memuat riwayat berikutnya.';
    } finally {
      _isLoadingMoreHistories = false;
      notifyListeners();
    }
  }
}
