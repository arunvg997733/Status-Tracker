class TrackingSession {
  final int? id;
  final String status; // 'Online' or 'Offline'
  final String startTime; // ISO 8601 string
  final String? endTime; // ISO 8601 string, null if active
  final int? duration; // Duration in seconds, null if active
  final bool isActive;

  TrackingSession({
    this.id,
    required this.status,
    required this.startTime,
    this.endTime,
    this.duration,
    required this.isActive,
  });

  /// Converts the TrackingSession to a map for database insertion/update
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'status': status,
      'start_time': startTime,
      'end_time': endTime,
      'duration': duration,
      'is_active': isActive ? 1 : 0,
    };
  }

  /// Restores a TrackingSession from a database map
  factory TrackingSession.fromMap(Map<String, dynamic> map) {
    return TrackingSession(
      id: map['id'] as int?,
      status: map['status'] as String,
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String?,
      duration: map['duration'] as int?,
      isActive: (map['is_active'] as int? ?? 0) == 1,
    );
  }

  /// Helper copy constructor to update session details
  TrackingSession copyWith({
    int? id,
    String? status,
    String? startTime,
    String? endTime,
    int? duration,
    bool? isActive,
  }) {
    return TrackingSession(
      id: id ?? this.id,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      duration: duration ?? this.duration,
      isActive: isActive ?? this.isActive,
    );
  }
}

class ActivitySession {
  final int? id;
  final String activity; // 'Walking', 'Still', 'In Vehicle'
  final String startTime; // ISO 8601 string
  final String? endTime; // ISO 8601 string, null if active
  final int? duration; // Duration in seconds, null if active
  final bool isActive;

  ActivitySession({
    this.id,
    required this.activity,
    required this.startTime,
    this.endTime,
    this.duration,
    required this.isActive,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'activity': activity,
      'start_time': startTime,
      'end_time': endTime,
      'duration': duration,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory ActivitySession.fromMap(Map<String, dynamic> map) {
    return ActivitySession(
      id: map['id'] as int?,
      activity: map['activity'] as String,
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String?,
      duration: map['duration'] as int?,
      isActive: (map['is_active'] as int? ?? 0) == 1,
    );
  }

  ActivitySession copyWith({
    int? id,
    String? activity,
    String? startTime,
    String? endTime,
    int? duration,
    bool? isActive,
  }) {
    return ActivitySession(
      id: id ?? this.id,
      activity: activity ?? this.activity,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      duration: duration ?? this.duration,
      isActive: isActive ?? this.isActive,
    );
  }
}

class RoutePoint {
  final int? id;
  final double latitude;
  final double longitude;
  final double speed;
  final double heading;
  final String timestamp; // ISO 8601 string

  RoutePoint({
    this.id,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.heading,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed,
      'heading': heading,
      'timestamp': timestamp,
    };
  }

  factory RoutePoint.fromMap(Map<String, dynamic> map) {
    return RoutePoint(
      id: map['id'] as int?,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      speed: (map['speed'] as num).toDouble(),
      heading: (map['heading'] as num).toDouble(),
      timestamp: map['timestamp'] as String,
    );
  }
}
