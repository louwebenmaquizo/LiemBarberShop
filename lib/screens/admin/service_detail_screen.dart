import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/catalog_service.dart';

class ServiceDetailScreen extends StatefulWidget {
  final String serviceId;
  final String? name;

  const ServiceDetailScreen({
    super.key,
    required this.serviceId,
    this.name,
  });

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _costController = TextEditingController();
  
  String? _selectedCategoryId;
  bool _isActive = true;
  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _priceController.dispose();
    _costController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load categories first
      final categories = await CatalogService.getAllCategories();
      
      // Get service by ID from API
      final service = await CatalogService.getServiceById(widget.serviceId);

      if (mounted) {
        setState(() {
          _categories = categories;
          
          if (service != null && service.isNotEmpty) {
            _nameController.text = service['name'] ?? '';
            _descriptionController.text = service['description'] ?? '';
            _durationController.text = (service['duration_minutes'] ?? 0).toString();
            
            // Handle price
            final priceValue = service['price'];
            if (priceValue != null) {
              if (priceValue is num) {
                _priceController.text = priceValue.toString();
              } else {
                _priceController.text = priceValue.toString();
              }
            }
            
            // Handle cost
            final costValue = service['cost'];
            if (costValue != null) {
              _costController.text = costValue.toString();
            }
            
            _selectedCategoryId = service['category_id'];
            
            // Handle is_active in different formats (boolean, int, string)
            final isActiveValue = service['is_active'];
            if (isActiveValue == null) {
              _isActive = true; // Default to active if null
            } else if (isActiveValue is bool) {
              _isActive = isActiveValue;
            } else if (isActiveValue is int) {
              _isActive = isActiveValue == 1; // 1 = active, 0 = inactive
            } else if (isActiveValue is String) {
              _isActive = isActiveValue == '1' || isActiveValue.toLowerCase() == 'true';
            } else {
              _isActive = true; // Default to active if unclear
            }
            
            _isLoading = false;
          } else {
            // If not found, use initial values from navigation
            _nameController.text = widget.name ?? '';
            _isLoading = false;
          }
        });
      }
    } catch (e) {
      print('Error loading service: $e');
      if (mounted) {
        // Use initial values as fallback
        setState(() {
          _nameController.text = widget.name ?? '';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Parse numeric values
      final duration = int.tryParse(_durationController.text) ?? 0;
      final price = double.tryParse(_priceController.text) ?? 0.0;
      final cost = _costController.text.isNotEmpty
          ? double.tryParse(_costController.text)
          : null;

      final serviceData = {
        'name': _nameController.text.trim(),
        'category_id': _selectedCategoryId, // Can be null if no category selected
        'duration_minutes': duration,
        'price': price,
        'cost': cost,
        'description': _descriptionController.text.trim(),
        'is_active': _isActive,
      };

      final result = await CatalogService.updateService(widget.serviceId, serviceData);

      if (mounted) {
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Service updated successfully',
                style: GoogleFonts.manrope(),
              ),
              backgroundColor: Colors.green,
            ),
          );
          // Navigate back after a short delay
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              Navigator.pop(context, true); // Return true to indicate update
            }
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'] ?? result['error'] ?? 'Failed to update service',
                style: GoogleFonts.manrope(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() {
          _isSaving = false;
        });
      }
    } catch (e) {
      print('Error saving service: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error saving service: $e',
              style: GoogleFonts.manrope(),
            ),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Edit Service',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xB25BBCFF),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Image Holder with Edit and Delete Icons
                    Center(
                      child: Stack(
                        children: [
                          // Round Image Holder
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey[200],
                              border: Border.all(
                                color: Colors.grey[300]!,
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/catalog/1.png',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.image,
                                    size: 60,
                                    color: Colors.grey[400],
                                  );
                                },
                              ),
                            ),
                          ),
                          // Edit Icon
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.edit,
                                  size: 18,
                                  color: Colors.black87,
                                ),
                                onPressed: () {
                                  // TODO: Implement edit image functionality
                                },
                              ),
                            ),
                          ),
                          // Delete Icon
                          Positioned(
                            bottom: 0,
                            left: 0,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.delete,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  // TODO: Implement delete image functionality
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Service Name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Service Name',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.badge),
                      ),
                      style: GoogleFonts.manrope(),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter service name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Category Dropdown
                    DropdownButtonFormField<String>(
                      value: _selectedCategoryId,
                      decoration: InputDecoration(
                        labelText: 'Category',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.category),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      style: GoogleFonts.manrope(
                        color: Colors.black87,
                      ),
                      dropdownColor: Colors.white,
                      icon: Icon(
                        Icons.arrow_drop_down,
                        color: Colors.black87,
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(
                            'No Category',
                            style: GoogleFonts.manrope(
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        ..._categories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category['category_id'],
                            child: Text(
                              category['name'] ?? '',
                              style: GoogleFonts.manrope(
                                color: Colors.black87,
                              ),
                            ),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategoryId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // Duration
                    TextFormField(
                      controller: _durationController,
                      decoration: InputDecoration(
                        labelText: 'Duration (minutes)',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.timer),
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter duration';
                        }
                        final duration = int.tryParse(value);
                        if (duration == null || duration <= 0) {
                          return 'Please enter a valid duration';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Price
                    TextFormField(
                      controller: _priceController,
                      decoration: InputDecoration(
                        labelText: 'Price',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.attach_money),
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter price';
                        }
                        final price = double.tryParse(value);
                        if (price == null || price <= 0) {
                          return 'Please enter a valid price';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Cost (optional)
                    TextFormField(
                      controller: _costController,
                      decoration: InputDecoration(
                        labelText: 'Cost (optional)',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.monetization_on),
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value != null && value.trim().isNotEmpty) {
                          final cost = double.tryParse(value);
                          if (cost == null || cost < 0) {
                            return 'Please enter a valid cost';
                          }
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignLabelWithHint: true,
                      ),
                      style: GoogleFonts.manrope(),
                      maxLines: 4,
                      minLines: 3,
                    ),
                    const SizedBox(height: 20),

                    // Active Status
                    SwitchListTile(
                      title: Text(
                        'Active',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        _isActive ? 'Service is active' : 'Service is inactive',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                        ),
                      ),
                      value: _isActive,
                      onChanged: (value) {
                        setState(() {
                          _isActive = value;
                        });
                      },
                      activeColor: const Color(0xB25BBCFF),
                    ),
                    const SizedBox(height: 32),

                    // Save Button
                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveService,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xB25BBCFF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSaving
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              'Save Changes',
                              style: GoogleFonts.manrope(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

