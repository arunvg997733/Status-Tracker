import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import '../models/tracking_model.dart';
import '../services/database_service.dart';
import '../services/connectivity_service.dart';

class BackgroundServiceManager {
  static final BackgroundServiceManager instance = BackgroundServiceManager._init();

  BackgroundServiceManager._init();

  /// Configures the background service. To be called in main().
  Future<void> initialize() async {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false, // User explicitly starts it via Start Tracking button
        isForegroundMode: true,
        notificationChannelId: 'connectivity_tracking_channel',
        initialNotificationTitle: 'Tracking Inactive',
        initialNotificationContent: 'Monitoring connectivity status...',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStartIos,
        onBackground: onBackgroundIos,
      ),
    );
  }

  /// Checks whether the background tracker is currently running
  Future<bool> isRunning() async {
    return await FlutterBackgroundService().isRunning();
  }

  /// Commands the service to spin up and start tracking
  void start() {
    FlutterBackgroundService().startService();
  }

  /// Commands the service to gracefully terminate
  void stop() {
    FlutterBackgroundService().invoke('stopService');
  }
}

/// Isolate entry-point for the background execution flow
@pragma('vm:entry-point')
Future<bool> onStart(ServiceInstance service) async {
  // Ensure plugins are initialized inside the background isolate context
  DartPluginRegistrant.ensureInitialized();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  // Graceful shutdown listener
  service.on('stopService').listen((event) async {
    final now = DateTime.now().toIso8601String();
    // Wrap up the active tracking session with the stop timestamp
    await DatabaseService.instance.closeActiveSession(now);
    
    // Broadcast stop details to UI thread
    service.invoke('onSessionStopped');
    
    await service.stopSelf();
  });

  final dbService = DatabaseService.instance;
  final connectivityService = ConnectivityService.instance;
  String? lastLoggedStatus;

  /// Closes current session and starts a new session on network changes
  Future<void> handleStatusChange(String newStatus) async {
    if (lastLoggedStatus == newStatus) return;

    final now = DateTime.now().toIso8601String();
    final activeSession = await dbService.getActiveSession();

    if (activeSession != null) {
      if (activeSession.status != newStatus) {
        // Finish old session
        await dbService.closeActiveSession(now);
        
        // Launch new session
        final newSession = TrackingSession(
          status: newStatus,
          startTime: now,
          isActive: true,
        );
        await dbService.insertSession(newSession);
        lastLoggedStatus = newStatus;
      } else {
        // Status remains the same, do not create duplicate
        lastLoggedStatus = newStatus;
      }
    } else {
      // First session launch or recovery
      final newSession = TrackingSession(
        status: newStatus,
        startTime: now,
        isActive: true,
      );
      await dbService.insertSession(newSession);
      lastLoggedStatus = newStatus;
    }

    // Refresh foreground notification alerts
    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        final alertColor = newStatus == 'Online' ? 'Active' : 'Offline';
        service.setForegroundNotificationInfo(
          title: "Connectivity: $newStatus",
          content: "Session tracking is currently $alertColor.",
        );
      }
    }

    // Broadcast session update details to UI isolate
    service.invoke('onSessionChanged', {
      'status': newStatus,
      'timestamp': now,
    });
  }

  // Core execution initiation check
  final initialStatus = await connectivityService.checkCurrentStatus();
  await handleStatusChange(initialStatus);

  // Setup streaming connectivity updates
  connectivityService.onStatusChanged.listen((newStatus) async {
    await handleStatusChange(newStatus);
  });

  return true;
}

@pragma('vm:entry-point')
bool onStartIos(ServiceInstance service) {
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
bool onBackgroundIos(ServiceInstance service) {
  // Required iOS background callback placeholder
  return true;
}
