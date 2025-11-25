import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/catalog_service.dart';
import 'service_detail_screen.dart';
import 'add_service_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredServices = [];
  List<Map<String, dynamic>> _allServices = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _statusFilter = 'active'; // 'active' = active only (default), 'inactive' = inactive only
  String? _selectedCategoryId; // Selected category filter (null = all categories)
  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadServices();
    _loadCategories();
    _searchController.addListener(_filterServices);
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await CatalogService.getAllCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
        });
      }
    } catch (e) {
      print('Error loading categories: $e');
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterServices);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final services = await CatalogService.getAllServices();
      setState(() {
        _allServices = services;
        _isLoading = false;
      });
      // Apply current filters after loading
      _filterServices();
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load services: $e';
        _isLoading = false;
      });
    }
  }

  void _filterServices() {
    final query = _searchController.text;
    
    // First filter by status
    // Schema: is_active = 1 for active, 0 for inactive
    List<Map<String, dynamic>> statusFiltered = _allServices;
    if (_statusFilter == 'active') {
      statusFiltered = _allServices.where((service) {
        final isActive = service['is_active'];
        // Catalog service now returns integer: 1 = active, 0 = inactive
        if (isActive is int) {
          return isActive == 1;
        }
        // Handle boolean (backward compatibility)
        if (isActive is bool) {
          return isActive == true;
        }
        // Handle string representation
        if (isActive is String) {
          return isActive == '1' || isActive.toLowerCase() == 'true';
        }
        // Default to active if unclear
        return true;
      }).toList();
    } else if (_statusFilter == 'inactive') {
      statusFiltered = _allServices.where((service) {
        final isActive = service['is_active'];
        // Catalog service now returns integer: 1 = active, 0 = inactive
        if (isActive is int) {
          return isActive == 0;
        }
        // Handle boolean (backward compatibility)
        if (isActive is bool) {
          return isActive == false;
        }
        // Handle string representation
        if (isActive is String) {
          return isActive == '0' || isActive.toLowerCase() == 'false';
        }
        // Default to inactive if unclear
        return false;
      }).toList();
    }
    
    // Then filter by category
    List<Map<String, dynamic>> categoryFiltered = statusFiltered;
    if (_selectedCategoryId != null) {
      categoryFiltered = statusFiltered.where((service) {
        return service['category_id'] == _selectedCategoryId;
      }).toList();
    }
    
    // Then filter by search query
    if (query.isEmpty) {
      setState(() {
        _filteredServices = categoryFiltered;
      });
    } else {
      final searchQuery = query.toLowerCase();
      setState(() {
        _filteredServices = categoryFiltered.where((service) {
          final name = (service['name'] ?? '').toLowerCase();
          final description = (service['description'] ?? '').toLowerCase();
          final category = (service['category_name'] ?? '').toLowerCase();
          return name.contains(searchQuery) || 
                 description.contains(searchQuery) || 
                 category.contains(searchQuery);
        }).toList();
      });
    }
  }
  
  void _showCategoryFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter by Category',
                    style: GoogleFonts.manrope(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // All Categories option
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Radio<String?>(
                  value: null,
                  groupValue: _selectedCategoryId,
                  onChanged: (value) {
                    setState(() {
                      _selectedCategoryId = value;
                    });
                    _filterServices();
                    Navigator.pop(context);
                  },
                ),
                title: Text(
                  'All Categories',
                  style: GoogleFonts.manrope(
                    fontWeight: _selectedCategoryId == null ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _selectedCategoryId = null;
                  });
                  _filterServices();
                  Navigator.pop(context);
                },
              ),
              // Category list
              ..._categories.map((category) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Radio<String?>(
                    value: category['category_id'],
                    groupValue: _selectedCategoryId,
                    onChanged: (value) {
                      setState(() {
                        _selectedCategoryId = value;
                      });
                      _filterServices();
                      Navigator.pop(context);
                    },
                  ),
                  title: Text(
                    category['name'] ?? '',
                    style: GoogleFonts.manrope(
                      fontWeight: _selectedCategoryId == category['category_id'] 
                          ? FontWeight.w600 
                          : FontWeight.normal,
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      _selectedCategoryId = category['category_id'];
                    });
                    _filterServices();
                    Navigator.pop(context);
                  },
                );
              }),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
  
  void _setStatusFilter(String? filter) {
    setState(() {
      _statusFilter = filter;
    });
    _filterServices();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Fixed Header Section
          Container(
            padding: const EdgeInsets.all(23),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search services...',
                      hintStyle: GoogleFonts.manrope(
                        color: Colors.grey[500],
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.grey,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    style: GoogleFonts.manrope(),
                  ),
                ),
                const SizedBox(height: 24),

                // Active/Inactive Filter Buttons
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.grey[300]!,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _setStatusFilter('active'),
                          child: Container(
                            height: 30,
                            decoration: BoxDecoration(
                              color: _statusFilter == 'active' ? Colors.black : Colors.white,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(11),
                                bottomLeft: Radius.circular(11),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Active Services',
                              style: GoogleFonts.manrope(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: _statusFilter == 'active' ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _setStatusFilter('inactive'),
                          child: Container(
                            height: 30,
                            decoration: BoxDecoration(
                              color: _statusFilter == 'inactive' ? Colors.black : Colors.white,
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(11),
                                bottomRight: Radius.circular(11),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Inactive Services',
                              style: GoogleFonts.manrope(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: _statusFilter == 'inactive' ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Catalog Title and Filter Button Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Catalog Title (left side, smaller)
                    Text(
                      'Catalog',
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    // Filter Button (right side) - Text first, then icon
                    TextButton(
                      onPressed: () => _showCategoryFilterDialog(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Filter',
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.filter_list,
                            size: 18,
                            color: Colors.black87,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Scrollable Services Grid
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 23),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 18),
                  // Services Grid
            _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            children: [
                              Text(
                                _errorMessage!,
                                style: GoogleFonts.manrope(
                                  color: Colors.red,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _loadServices,
                                child: Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _filteredServices.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Text(
                                'No services found',
                                style: GoogleFonts.manrope(
                                  color: Colors.grey[600],
                                ),
                              ),
                            ),
                          )
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: 0.62, // Adjusted for 150px image + content without overflow
                            ),
                            itemCount: _filteredServices.length,
                            itemBuilder: (context, index) {
                              return GestureDetector(
                                onTap: () async {
                                  final service = _filteredServices[index];
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ServiceDetailScreen(
                                        serviceId: service['service_id'] ?? '',
                                        name: service['name'],
                                      ),
                                    ),
                                  );
                                  // Reload services if updated
                                  if (result == true) {
                                    _loadServices();
                                  }
                                },
                                child: _buildServiceCard(_filteredServices[index]),
                              );
                            },
                          ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddServiceScreen(),
            ),
          );
          
          // Refresh list if service was added
          if (result == true) {
            _loadServices();
          }
        },
        backgroundColor: Colors.black,
        shape: const CircleBorder(),
        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
      ),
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
                // Price
                Text(
                  '\$${price.toStringAsFixed(2)}',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F8751), // Green color #0F8751
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

