import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart'
    as bg;
import 'services/database_service.dart';
import 'services/background_service.dart';
import 'models/tracking_model.dart';
import 'views/home_page.dart';

/// Global background geolocation headless task for Android when app is terminated.
@pragma('vm:entry-point')
void headlessTask(bg.HeadlessEvent headlessEvent) async {
  print('[BackgroundGeolocation HeadlessTask] ${headlessEvent.name}');

  if (headlessEvent.name == bg.Event.LOCATION) {
    bg.Location location = headlessEvent.event;
    final routePoint = RoutePoint(
      latitude: location.coords.latitude,
      longitude: location.coords.longitude,
      speed: location.coords.speed ?? 0.0,
      heading: location.coords.heading ?? 0.0,
      timestamp: location.timestamp,
    );
    await DatabaseService.instance.insertRoutePoint(routePoint);
  } else if (headlessEvent.name == bg.Event.ACTIVITYCHANGE) {
    bg.ActivityChangeEvent event = headlessEvent.event;
    final activityName = event.activity;

    const allowedActivities = ['walking', 'still', 'in_vehicle'];
    if (allowedActivities.contains(activityName)) {
      final mappedActivity = activityName == 'walking'
          ? 'Walking'
          : (activityName == 'still' ? 'Still' : 'In Vehicle');

      await DatabaseService.instance.handleActivityChange(mappedActivity);
    }
  }
}

void main() async {
  // Ensure Flutter engine bindings are fully established
  WidgetsFlutterBinding.ensureInitialized();

  // Register Android background geolocation headless task
  bg.BackgroundGeolocation.registerHeadlessTask(headlessTask);

  // Spin up SQLite database setup
  await DatabaseService.instance.database;

  // Configure Android and iOS background execution engines
  await BackgroundServiceManager.instance.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFF10B981), // Emerald
        scaffoldBackgroundColor: const Color(0xFFF8FAFC), // Light Slate-50 background
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFF0F172A)), // Dark Slate-900 icon
          titleTextStyle: TextStyle(
            color: Color(0xFF0F172A), // Dark Slate-900 title
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(0xFF334155)), // Dark Slate-700 text
        ),
      ),
      home: const HomePage(),
    );
  }
}
