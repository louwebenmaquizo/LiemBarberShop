import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/employee_service.dart';

class EmployeeDetailScreen extends StatefulWidget {
  final String staffId;
  final String? name;
  final String? role;

  const EmployeeDetailScreen({
    super.key,
    required this.staffId,
    this.name,
    this.role,
  });

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false; // Controls whether fields are editable

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _skillsController = TextEditingController();
  final TextEditingController _payRateController = TextEditingController();
  final TextEditingController _commissionRateController = TextEditingController();
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _loadEmployeeData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    _skillsController.dispose();
    _payRateController.dispose();
    _commissionRateController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployeeData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get employee by ID from API
      final employee = await EmployeeService.getEmployeeById(widget.staffId);

      if (employee != null && employee.isNotEmpty) {
        setState(() {
          _nameController.text = employee['name'] ?? '';
          _phoneController.text = employee['phone'] ?? '';
          _emailController.text = employee['email'] ?? '';
          _roleController.text = employee['role'] ?? '';
          _skillsController.text = employee['skills'] ?? '';
          
          // Handle pay_rate (could be int or double)
          final payRate = employee['pay_rate'];
          if (payRate != null) {
            _payRateController.text = payRate.toString();
          }
          
          // Handle commission_rate (could be int or double)
          final commissionRate = employee['commission_rate'];
          if (commissionRate != null) {
            _commissionRateController.text = commissionRate.toString();
          }
          
          // Handle is_active in different formats (boolean, int, string)
          final isActiveValue = employee['is_active'];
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
        });
      } else {
        // If not found, use initial values from navigation
        setState(() {
          _nameController.text = widget.name ?? '';
          _roleController.text = widget.role ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading employee: $e');
      // Use initial values as fallback
      setState(() {
        _nameController.text = widget.name ?? '';
        _roleController.text = widget.role ?? '';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveEmployee() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final updateData = {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
        'email': _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        'role': _roleController.text.trim(),
        'skills': _skillsController.text.trim().isEmpty ? null : _skillsController.text.trim(),
        'pay_rate': _payRateController.text.trim().isEmpty ? null : double.tryParse(_payRateController.text.trim()),
        'commission_rate': _commissionRateController.text.trim().isEmpty ? null : double.tryParse(_commissionRateController.text.trim()),
        'is_active': _isActive,
      };

      final result = await EmployeeService.updateEmployee(widget.staffId, updateData);

      if (result['success'] == true && mounted) {
        setState(() {
          _isEditing = false; // Disable editing after successful save
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Employee updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true to indicate update
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to update employee'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showDeleteConfirmationDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Warning Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_rounded,
                  color: Colors.red,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Delete Employee',
                style: GoogleFonts.manrope(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              // Message
              Text(
                'Are you sure you want to delete this employee?\nThis will set their status to inactive.\nThis action cannot be undone.',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Delete',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      await _deleteEmployee();
    }
  }

  Future<void> _deleteEmployee() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final result = await EmployeeService.deleteEmployee(widget.staffId);

      if (mounted) {
        setState(() {
          _isSaving = false;
        });

        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Employee deleted successfully',
                style: GoogleFonts.manrope(),
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate deletion
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'] ?? result['error'] ?? 'Failed to delete employee',
                style: GoogleFonts.manrope(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error deleting employee: $e',
              style: GoogleFonts.manrope(),
            ),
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
      appBar: AppBar(
        title: Text(
          'Employee Details',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (!_isLoading && _isEditing)
            TextButton(
              onPressed: _isSaving ? null : _saveEmployee,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Save',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xB25BBCFF),
                      ),
                    ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Circle Avatar with gradient and Edit/Delete Icons
                    Center(
                      child: Stack(
                        children: [
                          // Circle Avatar with gradient (blue to pink)
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xB25BBCFF), // Blue at top
                                  Color.fromARGB(177, 194, 221, 240),
                                  Color.fromARGB(255, 253, 163, 208), // Pink at bottom
                                ],
                              ),
                            ),
                            child: Center(
                              child: ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _nameController,
                                builder: (context, value, child) {
                                  final initial = widget.name?[0] ?? 'E';
                                  final current = value.text.isNotEmpty 
                                      ? value.text[0] 
                                      : initial;
                                  return Text(
                                    current.toUpperCase(),
                                    style: GoogleFonts.manrope(
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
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
                                icon: Icon(
                                  _isEditing ? Icons.check : Icons.edit,
                                  size: 18,
                                  color: _isEditing ? Colors.green : Colors.black87,
                                ),
                                onPressed: () {
                                  if (_isEditing) {
                                    // Save changes
                                    _saveEmployee();
                                  } else {
                                    // Enable editing
                                    setState(() {
                                      _isEditing = true;
                                    });
                                  }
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
                                  _showDeleteConfirmationDialog();
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Employee Name
                    TextFormField(
                      controller: _nameController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Name *',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                      ),
                      style: GoogleFonts.manrope(),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Name is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Phone
                    TextFormField(
                      controller: _phoneController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Phone',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 20),

                    // Email
                    TextFormField(
                      controller: _emailController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 20),

                    // Role
                    TextFormField(
                      controller: _roleController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Role *',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                      ),
                      style: GoogleFonts.manrope(),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Role is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Skills
                    TextFormField(
                      controller: _skillsController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Skills',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                      ),
                      style: GoogleFonts.manrope(),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),

                    // Pay Rate
                    TextFormField(
                      controller: _payRateController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Pay Rate',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                        prefixText: '\$ ',
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value != null && value.trim().isNotEmpty) {
                          if (double.tryParse(value.trim()) == null) {
                            return 'Enter a valid number';
                          }
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Commission Rate
                    TextFormField(
                      controller: _commissionRateController,
                      enabled: _isEditing,
                      readOnly: !_isEditing,
                      decoration: InputDecoration(
                        labelText: 'Commission Rate',
                        labelStyle: GoogleFonts.manrope(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isEditing ? Colors.grey[50] : Colors.grey[100],
                        suffixText: '%',
                      ),
                      style: GoogleFonts.manrope(),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value != null && value.trim().isNotEmpty) {
                          final rate = double.tryParse(value.trim());
                          if (rate == null) {
                            return 'Enter a valid number';
                          }
                          if (rate < 0 || rate > 100) {
                            return 'Rate must be between 0 and 100';
                          }
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Is Active
                    SwitchListTile(
                      title: Text(
                        'Active',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        _isActive ? 'Employee is active' : 'Employee is inactive',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      value: _isActive,
                      onChanged: _isEditing ? (value) {
                        setState(() {
                          _isActive = value;
                        });
                      } : null,
                    ),
                    // Save Button (only show when editing)
                    if (_isEditing) ...[
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveEmployee,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xB25BBCFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : Text(
                                  'Save Changes',
                                  style: GoogleFonts.manrope(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

