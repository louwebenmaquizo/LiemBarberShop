import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../services/catalog_service.dart';
import 'customer_catalog_screen.dart';
import 'customer_booking_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;
  
  const CustomerHomeScreen({super.key, this.userData});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  List<dynamic> _appointments = [];
  List<Map<String, dynamic>> _services = [];
  bool _isLoading = true;
  bool _isLoadingServices = true;
  String _customerName = 'Customer';
  String _customerPhone = '';
  String? _customerId;

  @override
  void initState() {
    super.initState();
    _loadCustomerData();
    _loadAppointments();
    _loadServices();
  }

  Future<void> _loadCustomerData() async {
    // Get customer name and phone from user data or customer record
    if (widget.userData != null) {
      final email = widget.userData!['email'] ?? '';
      final phone = widget.userData!['phone'] ?? '';
      
      setState(() {
        _customerName = widget.userData!['username'] ?? 
                       email.split('@')[0] ?? 
                       'Customer';
        _customerPhone = phone;
      });
      
      // Get customer_id by looking up customer by email or phone
      try {
        final customers = await ApiService.getCustomers();
        Map<String, dynamic>? customer;
        
        // Find customer by email or phone
        for (var c in customers) {
          final cEmail = (c['email'] ?? '').toString().toLowerCase();
          final cPhone = (c['phone'] ?? '').toString();
          if ((email.isNotEmpty && cEmail == email.toLowerCase()) ||
              (phone.isNotEmpty && cPhone == phone)) {
            customer = c as Map<String, dynamic>?;
            break;
          }
        }
        
        if (customer != null && customer['customer_id'] != null) {
          setState(() {
            _customerId = customer!['customer_id'];
            // Update phone if we found it in customer record
            if (_customerPhone.isEmpty && customer['phone'] != null) {
              _customerPhone = customer['phone'].toString();
            }
            // Update name if we found it in customer record
            if (customer['full_name'] != null) {
              _customerName = customer['full_name'].toString();
            }
          });
        }
      } catch (e) {
        print('Error loading customer data: $e');
      }
    }
  }

  Future<void> _loadAppointments() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load customer_id first if not already loaded
      if (_customerId == null && widget.userData != null) {
        await _loadCustomerData();
      }
      
      // Get appointments filtered by customer_id and upcoming only (no past appointments)
      final appointments = await ApiService.getAppointments(
        customerId: _customerId,
        upcomingOnly: true, // Only get upcoming appointments from today onwards
      );
      
      // Additional frontend filter to ensure no past appointments slip through
      // Use start_time if available (raw DATETIME from database), otherwise filter by formatted date
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final upcomingAppointments = appointments.where((apt) {
        try {
          // Prefer using start_time if available (raw DATETIME from database)
          if (apt['start_time'] != null) {
            try {
              final startTimeStr = apt['start_time'].toString();
              // Parse ISO format or MySQL DATETIME format: "YYYY-MM-DD HH:MM:SS"
              DateTime? appointmentDateTime;
              if (startTimeStr.contains('T')) {
                // ISO format
                appointmentDateTime = DateTime.tryParse(startTimeStr);
              } else {
                // MySQL DATETIME format: "YYYY-MM-DD HH:MM:SS"
                final parts = startTimeStr.split(' ');
                if (parts.length == 2) {
                  final dateParts = parts[0].split('-');
                  final timeParts = parts[1].split(':');
                  if (dateParts.length == 3 && timeParts.length >= 2) {
                    appointmentDateTime = DateTime(
                      int.tryParse(dateParts[0]) ?? 0,
                      int.tryParse(dateParts[1]) ?? 1,
                      int.tryParse(dateParts[2]) ?? 1,
                      int.tryParse(timeParts[0]) ?? 0,
                      int.tryParse(timeParts[1]) ?? 0,
                    );
                  }
                }
              }
              
              if (appointmentDateTime != null) {
                // Only include appointments from today onwards
                return appointmentDateTime.isAfter(now.subtract(const Duration(minutes: 1))) ||
                       appointmentDateTime.isAtSameMomentAs(today) ||
                       appointmentDateTime.isAfter(today);
              }
            } catch (e) {
              print('Error parsing start_time: $e');
            }
          }
          
          // Fallback: If start_time not available, exclude the appointment to be safe
          // (Backend should always provide start_time, so this is just a safety check)
          return false;
        } catch (e) {
          print('Error filtering appointment: $e');
          return false;
        }
      }).toList();
      
      setState(() {
        _appointments = upcomingAppointments;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading appointments: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoadingServices = true;
    });

    try {
      final services = await CatalogService.getAllServices();
      // Filter only active services for customer view
      setState(() {
        _services = services.where((service) {
          final isActive = service['is_active'];
          if (isActive is int) {
            return isActive == 1;
          }
          if (isActive is bool) {
            return isActive == true;
          }
          if (isActive is String) {
            return isActive == '1' || isActive.toLowerCase() == 'true';
          }
          return true; // Default to active if unclear
        }).toList();
        _isLoadingServices = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingServices = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading services: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Fixed Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(
                    color: Colors.grey[300]!,
                    width: 1,
                  ),
                ),
              ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Image on left, Icons on right
                Row(
                  children: [
                    // Customer Image (Left)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/admin_fes.jpg',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person,
                              size: 32,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                    ),
                    const Spacer(),
                    // Notification Icon (Right - in box)
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          size: 20,
                          color: Colors.black87,
                        ),
                        onPressed: () {
                          // TODO: Navigate to notifications
                        },
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Search Icon (Right - in box)
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.search,
                          size: 20,
                          color: Colors.black87,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CustomerCatalogScreen(),
                            ),
                          );
                        },
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Customer Name
                Text(
                  _customerName,
                  style: GoogleFonts.manrope(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                // Customer Phone Number
                if (_customerPhone.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        Icons.phone,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _customerPhone,
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'No phone number',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      color: Colors.grey[400],
                    ),
                  ),
                const SizedBox(height: 24),
                
                // Appointment Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Appointment',
                      style: GoogleFonts.manrope(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    if (_appointments.isNotEmpty && !_isLoading)
                      Text(
                        _getAppointmentDateLabel(_appointments.first),
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color.fromARGB(177, 122, 122, 122),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Appointment Card with Gradient
                if (_appointments.isNotEmpty && !_isLoading)
                  _buildAppointmentHeaderCard(_appointments.first)
                else
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFBC0E6), // Pink
                          Color(0xB25BBCFF), // Blue
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'No upcoming appointments',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                
                // Services Title and See All Button Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Services Title (left side)
                    Text(
                      'Services',
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    // See All Button (right side)
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CustomerCatalogScreen(userData: widget.userData),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: Text(
                        'See All',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color.fromARGB(177, 68, 68, 68),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Scrollable Content
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadAppointments,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    
                    // Services Grid (Limited to 5 items)
                    if (_isLoadingServices)
                      const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_services.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            'No services available',
                            style: GoogleFonts.manrope(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: 0.62,
                          ),
                          itemCount: _services.length > 10 ? 10 : _services.length,
                          itemBuilder: (context, index) {
                            return _buildServiceCard(_services[index]);
                          },
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }


  Widget _buildAppointmentHeaderCard(Map<String, dynamic> appointment) {
    // Parse date and time from appointment
    final dateStr = appointment['date'] ?? '';
    final timeStr = appointment['time'] ?? '';
    final serviceName = appointment['service_name'] ?? 'Service';
    final description = appointment['description'] ?? '';
    final category = appointment['category_name'] ?? appointment['category'] ?? '';
    final price = appointment['price'] ?? appointment['service_price'] ?? '0.00';
    
    return Stack(
      children: [
        // Main gradient container
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFBC0E6), // Pink
                Color(0xB25BBCFF), // Blue
              ],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Service Image (Left side)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/catalog/1.png',
                  width: 70,
                  height: 70,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.content_cut,
                        color: Colors.white,
                        size: 32,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              // Right side: Service name, Description, Category, Time and Price
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Service Name
                    Text(
                      serviceName,
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Description
                    if (description.isNotEmpty)
                      Text(
                        description,
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.9),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    // Category
                    if (category.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          style: GoogleFonts.manrope(
                            fontSize: 9,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    // Time and Price (inside rectangle, left side)
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 12,
                          color: Colors.white.withOpacity(0.9),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          timeStr.isNotEmpty ? timeStr : 'N/A',
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '\$${price.toString()}',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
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
        // Date outside rectangle in upper right corner
        if (dateStr.isNotEmpty)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                dateStr,
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xB25BBCFF),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _getAppointmentDateLabel(Map<String, dynamic> appointment) {
    try {
      // Try to use start_time if available (raw DATETIME from database)
      DateTime? appointmentDate;
      
      if (appointment['start_time'] != null) {
        try {
          final startTimeStr = appointment['start_time'].toString();
          // Parse ISO format or MySQL DATETIME format: "YYYY-MM-DD HH:MM:SS"
          if (startTimeStr.contains('T')) {
            // ISO format
            appointmentDate = DateTime.tryParse(startTimeStr);
          } else {
            // MySQL DATETIME format: "YYYY-MM-DD HH:MM:SS"
            final parts = startTimeStr.split(' ');
            if (parts.length == 2) {
              final dateParts = parts[0].split('-');
              if (dateParts.length == 3) {
                appointmentDate = DateTime(
                  int.tryParse(dateParts[0]) ?? 0,
                  int.tryParse(dateParts[1]) ?? 1,
                  int.tryParse(dateParts[2]) ?? 1,
                );
              }
            }
          }
        } catch (e) {
          print('Error parsing start_time for date label: $e');
        }
      }
      
      // Fallback: Parse formatted date string (format: "M d, Y" from backend)
      if (appointmentDate == null && appointment['date'] != null) {
        try {
          final dateStr = appointment['date'].toString();
          final dateParts = dateStr.replaceAll(',', '').split(' ');
          if (dateParts.length == 3) {
            final monthMap = {
              'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
              'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12
            };
            
            final month = monthMap[dateParts[0]];
            final day = int.tryParse(dateParts[1]);
            final year = int.tryParse(dateParts[2]);
            
            if (month != null && day != null && year != null) {
              appointmentDate = DateTime(year, month, day);
            }
          }
        } catch (e) {
          print('Error parsing formatted date for date label: $e');
        }
      }
      
      if (appointmentDate == null) {
        return '';
      }
      
      // Calculate difference in days
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final appointmentDay = DateTime(
        appointmentDate.year,
        appointmentDate.month,
        appointmentDate.day,
      );
      
      final difference = appointmentDay.difference(today).inDays;
      
      if (difference == 0) {
        return 'Today';
      } else if (difference == 1) {
        return 'Tomorrow';
      } else if (difference > 1) {
        return '$difference days left';
      } else {
        // Past date (shouldn't happen with our filtering, but handle it)
        return '';
      }
    } catch (e) {
      print('Error getting appointment date label: $e');
      return '';
    }
  }

  String _formatPrice(double price) {
    final priceString = price.toStringAsFixed(2);
    // Count all digits (excluding decimal point and $ sign)
    final digitsOnly = priceString.replaceAll(RegExp(r'[^\d]'), '');
    // If more than 4 digits, truncate and add "....."
    if (digitsOnly.length > 4) {
      // Get the integer part
      final integerPart = price.toInt();
      final integerString = integerPart.toString();
      // If integer part has more than 4 digits, show first 4 with ellipsis
      if (integerString.length > 4) {
        return '\$${integerString.substring(0, 4)}.....';
      }
      // Otherwise show integer part with ellipsis
      return '\$$integerString.....';
    }
    return '\$$priceString';
  }

  Widget _buildServiceCard(Map<String, dynamic> service) {
    // Get service data
    final name = service['name'] ?? 'Unknown Service';
    final description = service['description'] ?? '';
    
    // Handle price - can be int, double, or String from JSON
    final priceValue = service['price'];
    double price = 0.0;
    if (priceValue is int) {
      price = priceValue.toDouble();
    } else if (priceValue is double) {
      price = priceValue;
    } else if (priceValue is String) {
      price = double.tryParse(priceValue) ?? 0.0;
    } else if (priceValue is num) {
      price = priceValue.toDouble();
    }
    
    // Placeholder rating (5 stars for now, since there's no rating in schema)
    final rating = 4.5; // Placeholder rating

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey[300]!,
          width: 1,
        ),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          // Service Image
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            child: Image.asset(
              'assets/catalog/1.png',
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                // Fallback if image fails to load
                return Container(
                  height: 150,
                  width: double.infinity,
                  color: const Color(0xB25BBCFF),
                  child: Icon(
                    Icons.content_cut,
                    size: 40,
                    color: Colors.white.withOpacity(0.8),
                  ),
                );
              },
            ),
          ),
          // Service Details
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Service Name with Star and Rating on the right
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Star icon and rating
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star,
                          size: 14,
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          rating.toStringAsFixed(1),
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Description
                Text(
                  description.isEmpty ? 'No description' : description,
                  style: GoogleFonts.manrope(
                    fontSize: 10,
                    color: Colors.grey[600],
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Price and Book Now Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Price (with truncation if over 4 digits)
                    Flexible(
                      child: Text(
                        _formatPrice(price),
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F8751), // Green color #0F8751
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Book Now Button
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CustomerBookingScreen(
                              userData: widget.userData,
                              preSelectedService: service,
                            ),
                          ),
                        ).then((success) {
                          // Refresh appointments if booking was successful
                          if (success == true) {
                            _loadAppointments();
                          }
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xB25BBCFF), // Blue color
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Book Now',
                        style: GoogleFonts.manrope(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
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
    );
  }
}
