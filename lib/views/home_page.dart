import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../controllers/tracking_controller.dart';
import '../models/tracking_model.dart';
import '../widgets/session_tile.dart';


class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final TrackingController controller = Get.put(TrackingController());

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Status Tracker',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
                fontSize: 22.0,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        actions: [
          // Clear History Action Button
          Obx(() {
            final isActivityEmpty = controller.activitySessionsList.isEmpty;
            final isConnectivityEmpty = controller.sessionsList.isEmpty;
            if (isActivityEmpty && isConnectivityEmpty)
              return const SizedBox.shrink();
            return IconButton(
              tooltip: 'Clear Logs',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFF94A3B8), // slate400
                size: 24.0,
              ),
              onPressed: () {
                _showClearConfirmationDialog(context, controller);
              },
            );
          }),
          const SizedBox(width: 8.0),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Sleek Dashboard Status Panel
              _buildStatusPanel(controller),

              // 2. Google Maps Live Route View
              _buildMapCard(controller),

              // 3. Control Action Buttons
              _buildControlPanel(controller),

              const SizedBox(height: 16.0),

              // 4. Unified Session History Logs List Header
              _buildHistoryHeader(controller),

              const SizedBox(height: 12.0),

              // 5. Unified Scrollable Chronological Logs Content List
              _buildUnifiedLogsList(controller),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the glassmorphic status card showing real-time tracker updates
  Widget _buildStatusPanel(TrackingController controller) {
    return Obx(() {
      final isTracking = controller.isTracking.value;
      final status = controller.currentStatus.value;
      final activity = controller.currentActivity.value;

      // Determine active aesthetics
      Color statusColor;
      IconData statusIcon;
      String statusSubtext;

      if (!isTracking) {
        statusColor = const Color(0xFF64748B); // Slate-500
        statusIcon = Icons.power_settings_new_rounded;
        statusSubtext = 'Tracking Service Suspended';
      } else if (status == 'Online') {
        statusColor = const Color(0xFF10B981); // Emerald Green
        statusIcon = Icons.wifi_rounded;
        statusSubtext = 'Internet Connection Available';
      } else {
        statusColor = const Color(0xFFF59E0B); // Amber Yellow
        statusIcon = Icons.wifi_off_rounded;
        statusSubtext = 'Offline Mode Active';
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white, // Premium clean white background
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(color: statusColor.withOpacity(0.18), width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10.0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    PulsingStatusDot(color: statusColor),
                    const SizedBox(width: 12.0),
                    Text(
                      isTracking ? 'TRACKING ACTIVE' : 'INACTIVE',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 15.0,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                Icon(statusIcon, color: statusColor, size: 24.0),
              ],
            ),
            const SizedBox(height: 8.0),
            Text(
              statusSubtext,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(color: Colors.black12, height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildInfoGridItem(
                    label: 'ACTIVE INTERVAL',
                    value: isTracking
                        ? controller.activeDurationString.value
                        : '--:--',
                    icon: Icons.timer_outlined,
                  ),
                ),
                Container(width: 1, height: 36, color: Colors.black12),
                Expanded(
                  child: _buildInfoGridItem(
                    label: 'CURRENT ACTIVITY',
                    value: isTracking ? activity : 'Inactive',
                    icon: activity == 'Walking'
                        ? Icons.directions_walk_rounded
                        : (activity == 'In Vehicle'
                              ? Icons.directions_car_rounded
                              : Icons.accessibility_new_rounded),
                    iconColor: isTracking
                        ? const Color(0xFF0284C7)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildInfoGridItem({
    required String label,
    required String value,
    required IconData icon,
    Color? iconColor,
  }) {
    return Row(
      children: [
        Icon(icon, color: iconColor ?? const Color(0xFF64748B), size: 20),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 9.0,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 14.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Builds a map container utilizing real-time GPS coordinate points
  Widget _buildMapCard(TrackingController controller) {
    return Obx(() {
      final isTracking = controller.isTracking.value;
      final currentPos = controller.currentPosition.value;

      final CameraPosition initialPosition = CameraPosition(
        target: currentPos ?? const LatLng(0.0, 0.0),
        zoom: currentPos != null ? 16.0 : 2.0,
      );

      return Container(
        height: 220,
        margin: const EdgeInsets.only(bottom: 8.0),
        decoration: BoxDecoration(
          // color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(
            color: isTracking
                ? const Color(0xFF10B981).withOpacity(0.3)
                : const Color(0xFF64748B).withOpacity(0.2),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6.0),
          child: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: initialPosition,
                onMapCreated: (GoogleMapController mapCtrl) {
                  controller.mapController = mapCtrl;
                  if (currentPos != null) {
                    mapCtrl.animateCamera(CameraUpdate.newLatLng(currentPos));
                  }
                },
                polylines: controller.polylines,
                markers: controller.markers,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                zoomControlsEnabled: false,
                compassEnabled: true,
                mapToolbarEnabled: false,
              ),
              if (!isTracking && currentPos == null)
                Container(
                  color: const Color(0xFF0F172A).withOpacity(0.85),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.map_outlined,
                          color: Color(0xFF64748B),
                          size: 40.0,
                        ),
                        const SizedBox(height: 8.0),
                        const Text(
                          'Map Track Inactive',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        const Text(
                          'Press Start Tracking to begin live mapping.',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 11.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  /// Builds action triggers panel (Start/End tracking buttons)
  Widget _buildControlPanel(TrackingController controller) {
    return Obx(() {
      final isTracking = controller.isTracking.value;

      return Row(
        children: [
          // Start Tracking Button
          Expanded(
            child: _buildGradientButton(
              text: 'Start Tracking',
              icon: Icons.play_arrow_rounded,
              colors: isTracking
                  ? [
                      const Color(0xFFF1F5F9),
                      const Color(0xFFE2E8F0),
                    ] // Disabled Light Grays
                  : [
                      const Color(0xFF10B981),
                      const Color(0xFF059669),
                    ], // Active Emeralds
              isActive: !isTracking,
              onPressed: () => controller.startTracking(),
            ),
          ),
          const SizedBox(width: 12.0),
          // End Tracking Button
          Expanded(
            child: _buildGradientButton(
              text: 'End Tracking',
              icon: Icons.stop_rounded,
              colors: !isTracking
                  ? [
                      const Color(0xFFF1F5F9),
                      const Color(0xFFE2E8F0),
                    ] // Disabled Light Grays
                  : [
                      const Color(0xFFEF4444),
                      const Color(0xFFDC2626),
                    ], // Active Crimson/Reds
              isActive: isTracking,
              onPressed: () => controller.endTracking(),
            ),
          ),
        ],
      );
    });
  }

  /// Custom button generator supporting modern gradient structures and elevations
  Widget _buildGradientButton({
    required String text,
    required IconData icon,
    required List<Color> colors,
    required bool isActive,
    required VoidCallback onPressed,
  }) {
    return Container(
      height: 42.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.0),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: colors[0].withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isActive ? onPressed : null,
          borderRadius: BorderRadius.circular(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isActive
                    ? Colors.white
                    : const Color(0xFF94A3B8), // slate400
                size: 20.0,
              ),
              const SizedBox(width: 6.0),
              Text(
                text,
                style: TextStyle(
                  color: isActive
                      ? Colors.white
                      : const Color(0xFF94A3B8), // slate400
                  fontSize: 14.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sliding segmented selector to switch between logs
  /// Unified history header with combined logs counter
  Widget _buildHistoryHeader(TrackingController controller) {
    return Obx(() {
      final totalLogs = controller.sessionsList.length + controller.activitySessionsList.length;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Session History',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Text(
              '$totalLogs logs',
              style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    });
  }

  /// Displays connectivity and activity logs merged chronologically in a single unified list
  Widget _buildUnifiedLogsList(TrackingController controller) {
    return Expanded(
      child: Obx(() {
        final List<dynamic> combinedLogs = [
          ...controller.sessionsList,
          ...controller.activitySessionsList,
        ]..sort((a, b) => b.startTime.compareTo(a.startTime));

        if (combinedLogs.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: combinedLogs.length,
          itemBuilder: (context, index) {
            final log = combinedLogs[index];
            if (log is ActivitySession) {
              return ActivitySessionTile(session: log);
            } else {
              return SessionTile(session: log);
            }
          },
        );
      }),
    );
  }

  /// Empty state builder displayed when database records are missing
  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF1E293B), // slate800
                        width: 2.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      color: Color(0xFF475569), // slate600
                      size: 40.0,
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  const Text(
                    'No Logs Found',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  const Text(
                    'Tap "Start Tracking" above to gather logs.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8), // slate400
                      fontSize: 12.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Shows confirm dialog prior to executing database wipe
  void _showClearConfirmationDialog(
    BuildContext context,
    TrackingController controller,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
            side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
          ),
          title: const Text(
            'Clear All Log Data?',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to permanently delete all tracking sessions, route coordinates, and activity history? This cannot be undone.',
            style: TextStyle(color: Color(0xFF334155)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                controller.clearLogs();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Clear All',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Pulsing Status Dot displaying glow animations based on active states
class PulsingStatusDot extends StatefulWidget {
  final Color color;

  const PulsingStatusDot({Key? key, required this.color}) : super(key: key);

  @override
  State<PulsingStatusDot> createState() => _PulsingStatusDotState();
}

class _PulsingStatusDotState extends State<PulsingStatusDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.65,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withOpacity(0.18 * (2 - _animation.value)),
          ),
          child: Center(
            child: Container(
              width: 9 * _animation.value,
              height: 9 * _animation.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withOpacity(0.6),
                    blurRadius: 6.0 * _animation.value,
                    spreadRadius: 1.0 * _animation.value,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
