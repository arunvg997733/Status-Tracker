import 'package:flutter/material.dart';
import '../models/tracking_model.dart';
import '../utils/date_helper.dart';

class SessionTile extends StatelessWidget {
  final TrackingSession session;

  const SessionTile({Key? key, required this.session}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isOnline = session.status == 'Online';

    // Premium tailored colors
    final themeColor = isOnline
        ? const Color(0xFF10B981) // Emerald Green
        : const Color(0xFFF59E0B); // Amber/Gold Yellow

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
      decoration: BoxDecoration(
        color: Colors.white, // Premium clean white background
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: themeColor.withOpacity(0.18), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            // Status Icon Container
            Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: themeColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isOnline ? Icons.wifi : Icons.wifi_off,
                color: themeColor,
                size: 24.0,
              ),
            ),
            const SizedBox(width: 16.0),

            // Text Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        session.status,
                        style: TextStyle(
                          color: themeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16.0,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (session.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: Colors.redAccent.withOpacity(0.3),
                              width: 1.0,
                            ),
                          ),
                          child: const Text(
                            'LIVE NOW',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 9.0,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        )
                      else
                        Text(
                          DateHelper.formatDate(session.startTime),
                          style: const TextStyle(
                            color: Color(0xFF94A3B8), // slate400
                            fontSize: 12.0,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Timeline text
                      Text(
                        '${DateHelper.formatTime(session.startTime)} - ${session.isActive ? "Present" : DateHelper.formatTime(session.endTime)}',
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      // Duration badge
                      if (!session.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(20.0),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.08),
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            DateHelper.formatDuration(session.duration),
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 12.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActivitySessionTile extends StatelessWidget {
  final ActivitySession session;

  const ActivitySessionTile({Key? key, required this.session})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final activity = session.activity;

    // Customize color & icon based on activity
    Color themeColor;
    IconData iconData;
    if (activity == 'Walking') {
      themeColor = const Color(0xFF38BDF8); // Sky blue
      iconData = Icons.directions_walk_rounded;
    } else if (activity == 'In Vehicle') {
      themeColor = const Color(0xFFF472B6); // Pink
      iconData = Icons.directions_car_rounded;
    } else {
      themeColor = const Color(0xFF94A3B8); // Slate gray for Still
      iconData = Icons.accessibility_new_rounded;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
      decoration: BoxDecoration(
        color: Colors.white, // Premium clean white background
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: themeColor.withOpacity(0.18), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            // Status Icon Container
            Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: themeColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(iconData, color: themeColor, size: 24.0),
            ),
            const SizedBox(width: 16.0),

            // Text Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        activity,
                        style: TextStyle(
                          color: themeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16.0,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (session.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: Colors.redAccent.withOpacity(0.3),
                              width: 1.0,
                            ),
                          ),
                          child: const Text(
                            'LIVE NOW',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 9.0,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        )
                      else
                        Text(
                          DateHelper.formatDate(session.startTime),
                          style: const TextStyle(
                            color: Color(0xFF94A3B8), // slate400
                            fontSize: 12.0,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Timeline text
                      Text(
                        '${DateHelper.formatTime(session.startTime)} - ${session.isActive ? "Present" : DateHelper.formatTime(session.endTime)}',
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      // Duration badge
                      if (!session.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(20.0),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.08),
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            DateHelper.formatDuration(session.duration),
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 12.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
