import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final ConnectivityService instance = ConnectivityService._init();
  final Connectivity _connectivity = Connectivity();

  ConnectivityService._init();

  /// Maps lists of ConnectivityResult (for connectivity_plus 6.x+) to a standard string status
  String mapResultToStatus(List<ConnectivityResult> results) {
    if (results.isEmpty) return 'Offline';
    
    // If any connection type is active (except .none), status is Online
    final hasInternet = results.any((result) => result != ConnectivityResult.none);
    return hasInternet ? 'Online' : 'Offline';
  }

  /// Retrieves the current online/offline status asynchronously
  Future<String> checkCurrentStatus() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return mapResultToStatus(results);
    } catch (_) {
      return 'Offline';
    }
  }

  /// Exposes a stream of mapped status changes ('Online' or 'Offline')
  Stream<String> get onStatusChanged {
    return _connectivity.onConnectivityChanged.map((results) => mapResultToStatus(results));
  }
}
