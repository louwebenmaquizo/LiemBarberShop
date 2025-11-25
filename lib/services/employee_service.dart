import '../config/api_config.dart';
import 'api_service.dart' show ApiServiceExtension;

/// Employee Service
/// Contains all functions for employee-related operations
/// One function per screen/feature
class EmployeeService {
  // Employee Screen Functions
  
  /// Get all employees for the employee list screen (including inactive)
  /// Returns a list of employees with name, role, and basic info
  /// Excludes admin role and includes all active/inactive statuses
  static Future<List<Map<String, dynamic>>> getAllEmployees() async {
    try {
      // Include inactive employees by passing include_inactive=1
      final response = await ApiServiceExtension.get('${ApiConfig.baseUrl}/employees.php?include_inactive=1');
      
      if (response['success'] == true && response['data'] != null) {
        final employees = (response['data'] as List).map((employee) {
          // Preserve original is_active value (1 or 0)
          final isActive = employee['is_active'];
          return {
            'staff_id': employee['staff_id'] ?? '',
            'name': employee['name'] ?? '',
            'role': employee['role'] ?? '',
            'email': employee['email'] ?? '',
            'phone': employee['phone'] ?? '',
            'is_active': isActive, // Preserve original value (1, 0, true, false)
          };
        }).toList();
        return employees;
      }
      return [];
    } catch (e) {
      print('Error fetching employees: $e');
      return [];
    }
  }
  
  /// Search employees by name or role
  /// Used for filtering in the employee screen
  static Future<List<Map<String, dynamic>>> searchEmployees(String query) async {
    final allEmployees = await getAllEmployees();
    if (query.isEmpty) {
      return allEmployees;
    }
    
    final searchQuery = query.toLowerCase();
    return allEmployees.where((employee) {
      final name = (employee['name'] ?? '').toLowerCase();
      final role = (employee['role'] ?? '').toLowerCase();
      return name.contains(searchQuery) || role.contains(searchQuery);
    }).toList();
  }
  
  /// Get employee details by ID
  /// For employee detail screen
  static Future<Map<String, dynamic>?> getEmployeeById(String staffId) async {
    try {
      final response = await ApiServiceExtension.get('${ApiConfig.baseUrl}/employees.php?staff_id=$staffId');
      
      if (response['success'] == true && response['data'] != null) {
        final employee = response['data'] as Map<String, dynamic>;
        return {
          'staff_id': employee['staff_id'] ?? '',
          'name': employee['name'] ?? '',
          'role': employee['role'] ?? '',
          'email': employee['email'] ?? '',
          'phone': employee['phone'] ?? '',
          'skills': employee['skills'] ?? '',
          'pay_rate': employee['pay_rate'],
          'commission_rate': employee['commission_rate'],
          'is_active': employee['is_active'] ?? true,
        };
      }
      return null;
    } catch (e) {
      print('Error fetching employee by ID: $e');
      return null;
    }
  }
  
  /// Create new employee
  /// For add employee functionality (future implementation)
  static Future<Map<String, dynamic>> createEmployee(Map<String, dynamic> employeeData) async {
    try {
      final response = await ApiServiceExtension.post(
        '${ApiConfig.baseUrl}/employees.php',
        employeeData,
      );
      
      return response;
    } catch (e) {
      print('Error creating employee: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
  
  /// Update employee
  /// For edit employee functionality (future implementation)
  static Future<Map<String, dynamic>> updateEmployee(String staffId, Map<String, dynamic> employeeData) async {
    try {
      employeeData['staff_id'] = staffId;
      final response = await ApiServiceExtension.put(
        '${ApiConfig.baseUrl}/employees.php',
        employeeData,
      );
      
      return response;
    } catch (e) {
      print('Error updating employee: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
  
  /// Delete employee (soft delete - sets is_active to FALSE)
  /// For delete employee functionality (future implementation)
  static Future<Map<String, dynamic>> deleteEmployee(String staffId) async {
    try {
      final response = await ApiServiceExtension.delete(
        '${ApiConfig.baseUrl}/employees.php',
        {'staff_id': staffId},
      );
      
      return response;
    } catch (e) {
      print('Error deleting employee: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}

