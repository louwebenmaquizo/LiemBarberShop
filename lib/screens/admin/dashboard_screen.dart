import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/dashboard_service.dart';
import '../../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _dashboardData;
  
  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }
  
  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final data = await DashboardService.getDashboardData();
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Get next upcoming client/appointment
  Future<Map<String, dynamic>?> _getNextClient() async {
    // First try to get from dashboard data
    final nextClient = _dashboardData?['next_client'] as Map<String, dynamic>?;
    if (nextClient != null && nextClient.isNotEmpty) {
      return nextClient;
    }

    // If not in dashboard data, fetch from appointments API
    try {
      final appointments = await ApiService.getAppointments();
      if (appointments.isEmpty) return null;

      // Get current date/time
      final now = DateTime.now();
      
      // Find the next upcoming appointment
      Map<String, dynamic>? nextAppointment;
      DateTime? nextDateTime;

      for (var appointment in appointments) {
        try {
          // Parse appointment date and time
          final dateStr = appointment['appointment_date']?.toString() ?? '';
          final timeStr = appointment['appointment_time']?.toString() ?? '';
          
          if (dateStr.isEmpty || timeStr.isEmpty) continue;

          // Parse date (assuming format YYYY-MM-DD)
          final dateParts = dateStr.split('-');
          if (dateParts.length != 3) continue;
          
          // Parse time (assuming format HH:MM:SS or HH:MM)
          final timeParts = timeStr.split(':');
          if (timeParts.length < 2) continue;

          final appointmentDate = DateTime(
            int.parse(dateParts[0]),
            int.parse(dateParts[1]),
            int.parse(dateParts[2]),
            int.parse(timeParts[0]),
            int.parse(timeParts[1]),
          );

          // Check if this appointment is in the future
          if (appointmentDate.isAfter(now)) {
            if (nextDateTime == null || appointmentDate.isBefore(nextDateTime)) {
              nextDateTime = appointmentDate;
              nextAppointment = appointment;
            }
          }
        } catch (e) {
          print('Error parsing appointment: $e');
          continue;
        }
      }

      if (nextAppointment != null) {
        // Format the data to match expected structure
        return {
          'customer_name': nextAppointment['customer_name'] ?? 
                          nextAppointment['full_name'] ?? 
                          'Unknown Customer',
          'date': _formatDate(nextDateTime!),
          'time': _formatTime(nextDateTime),
          'service': nextAppointment['service_name'] ?? 'N/A',
          'employee': nextAppointment['employee_name'] ?? 'N/A',
        };
      }
    } catch (e) {
      print('Error fetching next client from appointments: $e');
    }

    return null;
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  // Color constants matching onboarding buttons
  static const Color blueColor = Color(0xB25BBCFF); // #5BBCFFB2
  static const Color pinkColor = Color(0xFFFBC0E6); // #FBC0E6

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    if (_dashboardData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Failed to load dashboard data',
                style: GoogleFonts.manrope(
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadDashboardData,
                child: Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dashboard Title
            Text(
              'Dashboard',
              style: GoogleFonts.manrope(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 24),

            // Section 1: Stats Cards (4 rectangular cards)
            _buildStatsCards(),
            const SizedBox(height: 32),

            // Section 2: Analytics Graph
            _buildAnalyticsSection(),
            const SizedBox(height: 32),

            // Section 3: Next Client
            _buildNextClientSection(),
            const SizedBox(height: 32),

            // Section 4: Recent Bookings Table
            _buildRecentBookingsSection(),
            const SizedBox(height: 32),

            // Section 5: Top-rated Barbers
            _buildTopRatedBarbersSection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // Section 1: Stats Cards
  Widget _buildStatsCards() {
    final stats = _dashboardData?['stats'] as Map<String, dynamic>? ?? {};
    final todayBookings = stats['today_bookings'] ?? 0;
    final totalBookings = stats['total_bookings'] ?? 0;
    final totalBarbers = stats['total_barbers'] ?? 0;
    // Handle both int and double from database
    final revenueTodayValue = stats['revenue_today'] ?? 0.0;
    final revenueToday = revenueTodayValue is int 
        ? revenueTodayValue.toDouble() 
        : (revenueTodayValue as num).toDouble();
    
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.2, // Further reduced to prevent overflow
      children: [
        _buildStatCard('Today\'s Booking', todayBookings.toString(), blueColor),
        _buildStatCard('Total Booking', totalBookings.toString(), pinkColor),
        _buildStatCard('Total Barbers', totalBarbers.toString(), pinkColor),
        _buildStatCard('Revenue Today', '\$${revenueToday.toStringAsFixed(2)}', blueColor),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: GoogleFonts.manrope(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Section 2: Analytics Graph
  Widget _buildAnalyticsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics',
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: Padding(
              padding: const EdgeInsets.only(left: 40, bottom: 30),
              child: _buildAnalyticsGraph(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsGraph() {
    // Get analytics data from API
    final analytics = _dashboardData?['analytics'] as Map<String, dynamic>? ?? {};
    final days = (analytics['days'] as List<dynamic>?)?.cast<String>() ?? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final values = (analytics['values'] as List<dynamic>?)?.cast<int>() ?? [0, 0, 0, 0, 0, 0, 0];
    
    // Ensure we have exactly 7 values
    final List<int> weeklyData = List.filled(7, 0);
    for (int i = 0; i < values.length && i < 7; i++) {
      weeklyData[i] = values[i];
    }

    return CustomPaint(
      painter: BarGraphPainter(weeklyData, days, blueColor, pinkColor),
      child: Container(),
    );
  }

  // Section 3: Next Client
  Widget _buildNextClientSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Next Client',
          style: GoogleFonts.manrope(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<Map<String, dynamic>?>(
          future: _getNextClient(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final nextClient = snapshot.data;
            
            // If no next client, show empty state
            if (nextClient == null || nextClient.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'No upcoming appointments',
                    style: GoogleFonts.manrope(
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              );
            }
            
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Top section - Blue background
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: blueColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _buildNextClientInfo(nextClient),
                    ),
                  ),
                  // Bottom section - White background with pink buttons
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: _buildActionButton('Reschedule', pinkColor),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildActionButton('Add Note', pinkColor),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildActionButton('Delete', pinkColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  List<Widget> _buildNextClientInfo(Map<String, dynamic> nextClient) {
    final List<Widget> widgets = [
      Row(
        children: [
          const Icon(Icons.person, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nextClient['customer_name'] ?? 'Unknown',
              style: GoogleFonts.manrope(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          const Icon(Icons.calendar_today, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            nextClient['date'] ?? 'N/A',
            style: GoogleFonts.manrope(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          const Icon(Icons.access_time, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            nextClient['time'] ?? 'N/A',
            style: GoogleFonts.manrope(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    ];

    if (nextClient['service'] != null && nextClient['service'] != 'N/A') {
      widgets.addAll([
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.content_cut, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                nextClient['service'] ?? 'N/A',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ),
          ],
        ),
      ]);
    }

    if (nextClient['employee'] != null && nextClient['employee'] != 'N/A') {
      widgets.addAll([
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.person_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                nextClient['employee'] ?? 'N/A',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ),
          ],
        ),
      ]);
    }

    return widgets;
  }

  Widget _buildActionButton(String label, Color color) {
    return ElevatedButton(
      onPressed: () {},
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        elevation: 0,
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // Section 4: Recent Bookings Table
  Widget _buildRecentBookingsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Booking',
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(
            ((_dashboardData?['recent_bookings'] as List?)?.length ?? 0).clamp(0, 8),
            (index) => _buildBookingRow(index),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingRow(int index) {
    final bookings = (_dashboardData?['recent_bookings'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    
    if (index >= bookings.length) {
      return const SizedBox.shrink();
    }
    
    final booking = bookings[index];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[300]!,
            width: 1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time column (first column)
          SizedBox(
            width: 70,
            child: Text(
              booking['time']?.toString() ?? 'N/A',
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Details column (second column)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  booking['customer'] ?? 'Unknown',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  booking['service'] ?? 'N/A',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            booking['schedule'] ?? 'N/A',
                            style: GoogleFonts.manrope(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person, size: 12, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            booking['employee'] ?? 'N/A',
                            style: GoogleFonts.manrope(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Section 5: Top-rated Barbers
  Widget _buildTopRatedBarbersSection() {
    final allBarbers = (_dashboardData?['top_barbers'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    
    // Filter only barbers with role = "barber" (case-insensitive)
    final barbers = allBarbers.where((b) {
      final role = (b['role'] ?? '').toString().toLowerCase();
      return role == 'barber';
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top-rated Barbers',
          style: GoogleFonts.manrope(
            fontSize: 20,
            fontWeight: FontWeight.normal,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 175,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: barbers.length,
            itemBuilder: (context, index) {
              return _buildBarberCard(barbers[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBarberCard(Map<String, dynamic> barber) {
    return Container(
      width: 130,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _DashboardScreenState.blueColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: blueColor.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Barber Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/images/top_r_fes.jpg',
              width: 120,
              height: 100,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 120,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 35,
                    color: Colors.white,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // Barber Name
          Text(
            barber['name'] ?? 'Unknown',
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.left,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          // Barber Role
          Text(
            barber['role'] ?? 'N/A',
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: Colors.white.withOpacity(0.9),
            ),
            textAlign: TextAlign.left,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// Custom painter for the bar graph
class BarGraphPainter extends CustomPainter {
  final List<int> data;
  final List<String> labels;
  final Color blueColor;
  final Color pinkColor;

  BarGraphPainter(this.data, this.labels, this.blueColor, this.pinkColor);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    
    final gridPaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 1;

    final textStyle = TextStyle(
      fontSize: 10,
      color: Colors.grey[600],
      fontFamily: 'Manrope',
    );

    // Draw Y-axis grid lines (0, 50, 100, 150, 200)
    const double maxValue = 200;
    const int gridLines = 5;
    final double availableHeight = (size.height - 30).clamp(1.0, double.infinity);
    final double stepY = availableHeight / (gridLines - 1); // Leave space for labels

    for (int i = 0; i < gridLines; i++) {
      final y = stepY * i;
      final value = (gridLines - 1 - i) * 50; // 200, 150, 100, 50, 0

      // Draw grid line
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gridPaint,
      );

      // Draw Y-axis label (left aligned)
      final textPainter = TextPainter(
        text: TextSpan(
          text: value.toString(),
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(-35, y - textPainter.height / 2));
    }

    // Draw X-axis labels (Mon-Sun)
    if (labels.isEmpty) return;
    final double stepX = size.width / labels.length;
    final double labelY = size.height - 10;

    for (int i = 0; i < labels.length; i++) {
      final x = stepX * i + stepX / 2;
      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, labelY));
    }

    // Draw bars
    if (data.isNotEmpty) {
      final graphHeight = size.height - 30; // Account for bottom labels
      final barWidth = stepX * 0.6; // Bar width is 60% of the step

      for (int i = 0; i < data.length; i++) {
        final x = stepX * i + stepX / 2;
        final normalizedValue = data[i] / maxValue;
        final barHeight = normalizedValue * graphHeight;
        final barTop = graphHeight - barHeight;

        // Alternate colors: even index = blue, odd index = pink
        final barColor = i % 2 == 0 ? blueColor : pinkColor;
        
        final barPaint = Paint()
          ..color = barColor
          ..style = PaintingStyle.fill;

        // Draw rounded rectangle for bar
        final barRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x - barWidth / 2,
            barTop,
            barWidth,
            barHeight,
          ),
          const Radius.circular(4),
        );

        canvas.drawRRect(barRect, barPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

