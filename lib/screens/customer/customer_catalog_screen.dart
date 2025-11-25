import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/catalog_service.dart';
import '../../services/employee_service.dart';
import 'customer_booking_screen.dart';

class CustomerCatalogScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;
  
  const CustomerCatalogScreen({super.key, this.userData});

  @override
  State<CustomerCatalogScreen> createState() => _CustomerCatalogScreenState();
}

class _CustomerCatalogScreenState extends State<CustomerCatalogScreen> {
  List<dynamic> _services = [];
  List<dynamic> _categories = [];
  List<dynamic> _barbers = [];
  bool _isLoading = true;
  String? _selectedCategoryId;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
    _loadCatalog();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load categories, services, and barbers in parallel
      final results = await Future.wait([
        CatalogService.getAllCategories(),
        CatalogService.getAllServices(),
        EmployeeService.getAllEmployees(),
      ]);
      
      final categories = results[0] as List<dynamic>;
      final services = results[1] as List<dynamic>;
      final employees = results[2] as List<dynamic>;
      
      print('✅ Loaded ${categories.length} categories: ${categories.map((c) => c['name']).toList()}');
      print('✅ Loaded ${services.length} services');
      print('✅ Loaded ${employees.length} employees');
      
      // Filter services to only active ones
      final activeServices = services.where((s) {
        final isActive = s['is_active'];
        if (isActive is bool) return isActive;
        if (isActive is int) return isActive == 1;
        if (isActive is String) return isActive == '1' || isActive.toLowerCase() == 'true';
        return true;
      }).toList();
      
      // Filter barbers to only active ones with role "barber"
      final barbers = employees.where((e) {
        final role = (e['role'] ?? '').toString().toLowerCase();
        final isActive = e['is_active'];
        bool active = false;
        if (isActive is bool) active = isActive;
        else if (isActive is int) active = isActive == 1;
        else if (isActive is String) active = isActive == '1' || isActive.toLowerCase() == 'true';
        return role == 'barber' && active;
      }).toList();
      
      print('✅ Filtered to ${activeServices.length} active services');
      print('✅ Filtered to ${barbers.length} active barbers');
      
      setState(() {
        _categories = categories;
        _services = activeServices;
        _barbers = barbers;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading catalog: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading catalog: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  List<dynamic> get _filteredServices {
    var filtered = _services;
    
    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((service) {
        final name = (service['name'] ?? '').toString().toLowerCase();
        final description = (service['description'] ?? '').toString().toLowerCase();
        final category = (service['category_name'] ?? '').toString().toLowerCase();
        return name.contains(query) || description.contains(query) || category.contains(query);
      }).toList();
    }
    
    // Filter by category
    if (_selectedCategoryId != null) {
      filtered = filtered.where((service) {
        return service['category_id'] == _selectedCategoryId;
      }).toList();
    }
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Services Catalog',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Fixed Header Section
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Bar
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search services...',
                            hintStyle: GoogleFonts.manrope(
                              color: Colors.grey[600],
                            ),
                            prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          style: GoogleFonts.manrope(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Categories (Horizontal Scrollable)
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _buildCategoryChip(null, 'All'),
                            const SizedBox(width: 8),
                            ..._categories.map((category) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _buildCategoryChip(
                                    category['category_id'],
                                    category['name'] ?? 'Unknown',
                                  ),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      // Popular Barber Section
                      Text(
                        'Popular Barber',
                        style: GoogleFonts.manrope(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Barber Avatars (Horizontal Scrollable)
                      SizedBox(
                        height: 100,
                        child: _barbers.isEmpty
                            ? Center(
                                child: Text(
                                  'No barbers available',
                                  style: GoogleFonts.manrope(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _barbers.length,
                                itemBuilder: (context, index) {
                                  final barber = _barbers[index];
                                  return _buildBarberAvatar(barber);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                
                // Scrollable Services Grid
                Expanded(
                  child: _filteredServices.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.store_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchQuery.isNotEmpty || _selectedCategoryId != null
                                    ? 'No services found'
                                    : 'No services available',
                                style: GoogleFonts.manrope(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadCatalog,
                          child: GridView.builder(
                            padding: const EdgeInsets.all(16),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.62,
                            ),
                            itemCount: _filteredServices.length,
                            itemBuilder: (context, index) {
                              final service = _filteredServices[index];
                              return _buildServiceCard(service);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildCategoryChip(String? categoryId, String name) {
    final isSelected = _selectedCategoryId == categoryId;
    return FilterChip(
      label: Text(name),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedCategoryId = selected ? categoryId : null;
        });
      },
      selectedColor: const Color(0xB25BBCFF),
      labelStyle: GoogleFonts.manrope(
        color: isSelected ? Colors.white : Colors.black,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildBarberAvatar(Map<String, dynamic> barber) {
    final name = barber['name'] ?? 'Barber';
    return GestureDetector(
      onTap: () {
        _showBarberInfoModal(barber);
      },
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            // Circle Avatar with gradient
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xB25BBCFF), // Blue
                    Color(0xFFFBC0E6), // Pink
                  ],
                ),
              ),
              child: Center(
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'B',
                  style: GoogleFonts.manrope(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Barber Name
            Text(
              name,
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showBarberInfoModal(Map<String, dynamic> barber) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Barber Avatar
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xB25BBCFF), // Blue
                      Color(0xFFFBC0E6), // Pink
                    ],
                  ),
                ),
                child: Center(
                  child: Text(
                    (barber['name'] ?? 'B').toString().isNotEmpty
                        ? (barber['name'] ?? 'B').toString()[0].toUpperCase()
                        : 'B',
                    style: GoogleFonts.manrope(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Barber Name
              Text(
                barber['name'] ?? 'Unknown',
                style: GoogleFonts.manrope(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              // Email
              _buildInfoRow(Icons.email, 'Email', barber['email'] ?? 'N/A'),
              const SizedBox(height: 12),
              // Role
              _buildInfoRow(Icons.work, 'Role', barber['role'] ?? 'N/A'),
              const SizedBox(height: 24),
              // Close Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xB25BBCFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Close',
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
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
                        );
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
}

