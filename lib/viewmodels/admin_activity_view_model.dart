import '../core/network/api_exception.dart';
import '../models/activity_history.dart';
import '../models/admin_notification.dart';
import '../repositories/admin_repository.dart';
import 'base_view_model.dart';

/// Mengelola tab Aktivitas Admin: daftar notifikasi dan riwayat aktivitas.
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

  List<AdminNotification> get notifications => _notifications;
  List<ActivityHistory> get histories => _histories;
  bool? get notificationFilter => _notificationFilter;
  bool get isLoadingNotifications => _isLoadingNotifications;
  bool get isLoadingHistories => _isLoadingHistories;
  String? get notificationsError => _notificationsError;
  String? get historiesError => _historiesError;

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
    notifyListeners();

    try {
      final result = await _repository.fetchNotifications(
        isRead: _notificationFilter,
        page: 1,
      );
      _notifications = result.items;
    } on ApiException catch (error) {
      _notificationsError = error.message;
    } catch (_) {
      _notificationsError = 'Gagal memuat notifikasi.';
    } finally {
      _isLoadingNotifications = false;
      notifyListeners();
    }
  }

  Future<void> loadHistories() async {
    _isLoadingHistories = true;
    _historiesError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchHistories(page: 1);
      _histories = result.items;
    } on ApiException catch (error) {
      _historiesError = error.message;
    } catch (_) {
      _historiesError = 'Gagal memuat riwayat aktivitas.';
    } finally {
      _isLoadingHistories = false;
      notifyListeners();
    }
  }
}
