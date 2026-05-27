import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/tracking_model.dart';
import '../services/database_service.dart';
import '../services/background_service.dart';
import '../utils/date_helper.dart';

class TrackingController extends GetxController {
  final RxBool isTracking = false.obs;
  final RxString currentStatus = 'Inactive'.obs;
  final RxString currentActivity = 'Inactive'.obs;
  final RxList<TrackingSession> sessionsList = <TrackingSession>[].obs;
  final RxList<ActivitySession> activitySessionsList = <ActivitySession>[].obs;
  final Rxn<TrackingSession> activeSession = Rxn<TrackingSession>();
  final RxString activeDurationString = '0 sec'.obs;

  // Google Maps and route tracking state
  final RxList<LatLng> routePolylinePoints = <LatLng>[].obs;
  final RxSet<Polyline> polylines = <Polyline>{}.obs;
  final RxSet<Marker> markers = <Marker>{}.obs;
  final Rxn<LatLng> currentPosition = Rxn<LatLng>();
  GoogleMapController? mapController;

  Timer? _tickerTimer;
  StreamSubscription? _changedSubscription;
  StreamSubscription? _stoppedSubscription;

  @override
  void onInit() {
    super.onInit();
    configureBackgroundGeolocation();
    restoreRouteAndState();
    checkServiceState();
    setupListeners();
    loadSessions();
  }

  @override
  void onClose() {
    _tickerTimer?.cancel();
    _changedSubscription?.cancel();
    _stoppedSubscription?.cancel();
    mapController?.dispose();
    super.onClose();
  }

  /// Sets up BackgroundGeolocation listeners and configuration
  void configureBackgroundGeolocation() {
    bg.BackgroundGeolocation.onLocation((bg.Location location) async {
      print('[BackgroundGeolocation onLocation] $location');
      final pos = LatLng(location.coords.latitude, location.coords.longitude);
      currentPosition.value = pos;
      
      final routePoint = RoutePoint(
        latitude: location.coords.latitude,
        longitude: location.coords.longitude,
        speed: location.coords.speed ?? 0.0,
        heading: location.coords.heading ?? 0.0,
        timestamp: location.timestamp,
      );
      await DatabaseService.instance.insertRoutePoint(routePoint);
      routePolylinePoints.add(pos);
      _updatePolylinesAndMarkers();
      
      // Center Google Maps camera on location change
      mapController?.animateCamera(CameraUpdate.newLatLng(pos));
    });

    bg.BackgroundGeolocation.onActivityChange((bg.ActivityChangeEvent event) async {
      print('[BackgroundGeolocation onActivityChange] $event');
      final activityName = event.activity;
      const allowedActivities = ['walking', 'still', 'in_vehicle'];
      if (allowedActivities.contains(activityName)) {
        final mappedActivity = activityName == 'walking' 
            ? 'Walking' 
            : (activityName == 'still' ? 'Still' : 'In Vehicle');
            
        await DatabaseService.instance.handleActivityChange(mappedActivity);
        currentActivity.value = mappedActivity;
        await loadSessions();
      }
    });

    bg.BackgroundGeolocation.ready(bg.Config(
      desiredAccuracy: bg.Config.DESIRED_ACCURACY_HIGH,
      distanceFilter: 10.0,
      stopOnTerminate: false,
      startOnBoot: true,
      debug: false,
      logLevel: bg.Config.LOG_LEVEL_OFF,
      enableHeadless: true,
    )).then((state) async {
      if (state.enabled) {
        isTracking.value = true;
        final activeActivity = await DatabaseService.instance.getActiveActivitySession();
        currentActivity.value = activeActivity?.activity ?? 'Still';
      }
    });
  }

  /// Restores route polylines and tracking state from SQLite on app restart
  Future<void> restoreRouteAndState() async {
    final points = await DatabaseService.instance.getAllRoutePoints();
    if (points.isNotEmpty) {
      routePolylinePoints.assignAll(points.map((p) => LatLng(p.latitude, p.longitude)).toList());
      currentPosition.value = LatLng(points.last.latitude, points.last.longitude);
      _updatePolylinesAndMarkers();
    }

    final state = await bg.BackgroundGeolocation.state;
    if (state.enabled) {
      isTracking.value = true;
      final activeActivity = await DatabaseService.instance.getActiveActivitySession();
      currentActivity.value = activeActivity?.activity ?? 'Still';

      final activeConnectivity = await DatabaseService.instance.getActiveSession();
      currentStatus.value = activeConnectivity?.status ?? 'Online';
      activeSession.value = activeConnectivity;
      _startTicker();
    }
  }

  /// Redraws route polylines and markers (Start/Current)
  void _updatePolylinesAndMarkers() {
    if (routePolylinePoints.isEmpty) {
      polylines.clear();
      markers.clear();
      return;
    }

    polylines.assign(Polyline(
      polylineId: const PolylineId('route_polyline'),
      points: routePolylinePoints.toList(),
      color: const Color(0xFF10B981), // Emerald Green
      width: 6,
    ));

    final Set<Marker> newMarkers = {};
    // Start Marker
    newMarkers.add(Marker(
      markerId: const MarkerId('start_marker'),
      position: routePolylinePoints.first,
      infoWindow: const InfoWindow(title: 'Start Location'),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
    ));

    // End (Current) Marker
    if (routePolylinePoints.length > 1) {
      newMarkers.add(Marker(
        markerId: const MarkerId('end_marker'),
        position: routePolylinePoints.last,
        infoWindow: const InfoWindow(title: 'Current Location'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ));
    }
    
    markers.assignAll(newMarkers);
  }

  /// Checks the background service's running state and recovers tracking context if active
  Future<void> checkServiceState() async {
    final running = await BackgroundServiceManager.instance.isRunning();
    isTracking.value = running;

    if (running) {
      final active = await DatabaseService.instance.getActiveSession();
      activeSession.value = active;
      if (active != null) {
        currentStatus.value = active.status;
        _startTicker();
      } else {
        currentStatus.value = 'Unknown';
      }
    } else {
      currentStatus.value = 'Inactive';
      activeSession.value = null;
      activeDurationString.value = '0 sec';
      _tickerTimer?.cancel();
    }
  }

  /// Sets up listeners to isolate message events
  void setupListeners() {
    final service = FlutterBackgroundService();

    _changedSubscription = service.on('onSessionChanged').listen((event) async {
      isTracking.value = true;
      await loadSessions();
      final active = await DatabaseService.instance.getActiveSession();
      activeSession.value = active;

      if (active != null) {
        currentStatus.value = active.status;
        _startTicker();
      }
    });

    _stoppedSubscription = service.on('onSessionStopped').listen((event) async {
      isTracking.value = false;
      currentStatus.value = 'Inactive';
      currentActivity.value = 'Inactive';
      activeSession.value = null;
      activeDurationString.value = '0 sec';
      _tickerTimer?.cancel();
      await loadSessions();
    });
  }

  /// Starts the tracking process
  Future<void> startTracking() async {
    if (isTracking.value) return;

    // Start background geolocation tracking
    await bg.BackgroundGeolocation.start();

    // Start background connectivity monitoring service
    BackgroundServiceManager.instance.start();
    isTracking.value = true;

    // Set initial activity state
    final now = DateTime.now().toIso8601String();
    await DatabaseService.instance.handleActivityChange('Still');
    currentActivity.value = 'Still';

    await checkServiceState();
    await loadSessions();
  }

  /// Ends the tracking process
  Future<void> endTracking() async {
    if (!isTracking.value) return;

    // Stop background location tracking
    await bg.BackgroundGeolocation.stop();

    // Stop background connectivity monitoring service
    BackgroundServiceManager.instance.stop();

    // Close sessions in SQLite
    final now = DateTime.now().toIso8601String();
    await DatabaseService.instance.closeActiveSession(now);
    await DatabaseService.instance.closeActiveActivitySession(now);

    isTracking.value = false;
    currentStatus.value = 'Inactive';
    currentActivity.value = 'Inactive';
    activeSession.value = null;
    activeDurationString.value = '0 sec';
    _tickerTimer?.cancel();

    await loadSessions();
  }

  /// Retrieves the history list from SQLite
  Future<void> loadSessions() async {
    final list = await DatabaseService.instance.getAllSessions();
    sessionsList.assignAll(list);

    final actList = await DatabaseService.instance.getAllActivitySessions();
    activitySessionsList.assignAll(actList);
  }

  /// Wipes all tracking records from local database
  Future<void> clearLogs() async {
    await DatabaseService.instance.clearAllSessions();
    await DatabaseService.instance.clearAllActivitySessions();
    await DatabaseService.instance.clearAllRoutePoints();
    routePolylinePoints.clear();
    polylines.clear();
    markers.clear();
    currentPosition.value = null;
    await checkServiceState();
    await loadSessions();
  }

  /// Ticks the duration count upwards every second for the active session
  void _startTicker() {
    _tickerTimer?.cancel();
    
    // Initial compute
    _updateTickerValue();

    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTickerValue();
    });
  }

  void _updateTickerValue() {
    final active = activeSession.value;
    if (active != null) {
      final start = DateTime.parse(active.startTime);
      final elapsedSeconds = DateTime.now().difference(start).inSeconds;
      activeDurationString.value = DateHelper.formatDuration(elapsedSeconds >= 0 ? elapsedSeconds : 0);
    } else {
      activeDurationString.value = '0 sec';
      _tickerTimer?.cancel();
    }
  }
}
