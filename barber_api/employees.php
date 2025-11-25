<?php
// Start output buffering to catch any unexpected output
ob_start();

// Suppress error display and ensure clean JSON output
error_reporting(E_ALL);
ini_set('display_errors', 0);
ini_set('log_errors', 1);

require_once 'config.php';

// Clear any output that might have been generated
ob_clean();

try {
    $conn = getDBConnection();
    $method = $_SERVER['REQUEST_METHOD'];
} catch (Exception $e) {
    sendResponse(false, null, 'Database connection error: ' . $e->getMessage());
}

switch ($method) {
    case 'GET':
        // Check if requesting a specific employee by ID
        $staff_id = $_GET['staff_id'] ?? '';
        
        if (!empty($staff_id)) {
            // Get single employee by ID
            $stmt = $conn->prepare("SELECT 
                        staff_id, 
                        user_id, 
                        name, 
                        phone, 
                        email, 
                        role, 
                        skills, 
                        pay_rate, 
                        commission_rate, 
                        profile_photo, 
                        is_active,
                        created_at,
                        updated_at
                      FROM staff 
                      WHERE staff_id = ?");
            $stmt->bind_param("s", $staff_id);
            $stmt->execute();
            $result = $stmt->get_result();
            
            if ($result && $result->num_rows > 0) {
                $employee = $result->fetch_assoc();
                sendResponse(true, $employee);
            } else {
                sendResponse(false, null, 'Employee not found');
            }
            $stmt->close();
        } else {
            // Get all employees/staff (including inactive)
            // Check if include_inactive parameter is set
            $include_inactive = $_GET['include_inactive'] ?? '0';
            
            $query = "SELECT 
                        staff_id, 
                        user_id, 
                        name, 
                        phone, 
                        email, 
                        role, 
                        skills, 
                        pay_rate, 
                        commission_rate, 
                        profile_photo, 
                        is_active,
                        created_at,
                        updated_at
                      FROM staff 
                      WHERE role != 'admin'";
            
            // Only filter by is_active if include_inactive is not set
            if ($include_inactive != '1') {
                $query .= " AND is_active = TRUE";
            }
            
            $query .= " ORDER BY name ASC";
            
            $result = $conn->query($query);
            $employees = [];
            
            if ($result) {
                while ($row = $result->fetch_assoc()) {
                    $employees[] = $row;
                }
                sendResponse(true, $employees);
            } else {
                sendResponse(false, null, 'Error fetching employees: ' . $conn->error);
            }
        }
        break;
        
    case 'POST':
        // Create new employee
        try {
            $input = json_decode(file_get_contents('php://input'), true);
            
            if (json_last_error() !== JSON_ERROR_NONE) {
                sendResponse(false, null, 'Invalid JSON data: ' . json_last_error_msg());
                break;
            }
            
            // Validate required fields
            if (empty($input['name']) || empty($input['role'])) {
                sendResponse(false, null, 'Name and role are required');
                break;
            }
            
            $staff_id = 'ST' . str_pad(rand(1, 99999), 5, '0', STR_PAD_LEFT);
            
            // Handle is_active - convert to boolean/int
            $is_active = true; // Default
            if (isset($input['is_active'])) {
                if (is_bool($input['is_active'])) {
                    $is_active = $input['is_active'];
                } else if (is_int($input['is_active'])) {
                    $is_active = $input['is_active'] == 1;
                } else if (is_string($input['is_active'])) {
                    $is_active = $input['is_active'] == '1' || strtolower($input['is_active']) == 'true';
                }
            }
            $is_active_int = $is_active ? 1 : 0;
            
            // Handle null values for optional fields - convert empty strings to null
            $user_id = isset($input['user_id']) && $input['user_id'] !== '' ? $input['user_id'] : null;
            $phone = isset($input['phone']) && $input['phone'] !== '' ? $input['phone'] : null;
            $email = isset($input['email']) && $input['email'] !== '' ? $input['email'] : null;
            $skills = isset($input['skills']) && $input['skills'] !== '' ? $input['skills'] : null;
            $profile_photo = isset($input['profile_photo']) && $input['profile_photo'] !== '' ? $input['profile_photo'] : null;
            
            // For numeric fields, use 0.0 if null (MySQLi bind_param doesn't handle null well for doubles)
            $pay_rate = isset($input['pay_rate']) && $input['pay_rate'] !== '' && $input['pay_rate'] !== null ? floatval($input['pay_rate']) : 0.0;
            $commission_rate = isset($input['commission_rate']) && $input['commission_rate'] !== '' && $input['commission_rate'] !== null ? floatval($input['commission_rate']) : 0.0;
            
            // Build SQL with COALESCE for null handling or use conditional INSERT
            $stmt = $conn->prepare("INSERT INTO staff (staff_id, user_id, name, phone, email, role, skills, pay_rate, commission_rate, profile_photo, is_active) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
            
            if (!$stmt) {
                sendResponse(false, null, 'Prepare failed: ' . $conn->error);
                break;
            }
            
            $stmt->bind_param("sssssssddsi", 
                $staff_id,
                $user_id,
                $input['name'],
                $phone,
                $email,
                $input['role'],
                $skills,
                $pay_rate,
                $commission_rate,
                $profile_photo,
                $is_active_int
            );
            
            if (!$stmt->execute()) {
                sendResponse(false, null, 'Failed to create employee: ' . $stmt->error);
                $stmt->close();
                break;
            }
            
            if ($stmt->affected_rows > 0) {
                sendResponse(true, ['staff_id' => $staff_id]);
            } else {
                sendResponse(false, null, 'Failed to create employee: No rows affected');
            }
            $stmt->close();
        } catch (Exception $e) {
            sendResponse(false, null, 'Error creating employee: ' . $e->getMessage());
        }
        break;
        
    case 'PUT':
        // Update employee
        $input = json_decode(file_get_contents('php://input'), true);
        $staff_id = $input['staff_id'] ?? '';
        
        if (empty($staff_id)) {
            sendResponse(false, null, 'Staff ID is required');
            break;
        }
        
        $updates = [];
        $params = [];
        $types = '';
        
        $fields = ['name', 'phone', 'email', 'role', 'skills', 'pay_rate', 'commission_rate', 'profile_photo', 'is_active'];
        foreach ($fields as $field) {
            if (isset($input[$field])) {
                $updates[] = "$field = ?";
                $params[] = $input[$field];
                $types .= $field === 'pay_rate' || $field === 'commission_rate' ? 'd' : ($field === 'is_active' ? 'i' : 's');
            }
        }
        
        if (empty($updates)) {
            sendResponse(false, null, 'No fields to update');
            break;
        }
        
        $params[] = $staff_id;
        $types .= 's';
        
        $query = "UPDATE staff SET " . implode(', ', $updates) . " WHERE staff_id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        
        if ($stmt->affected_rows >= 0) {
            sendResponse(true, ['staff_id' => $staff_id, 'updated' => true]);
        } else {
            sendResponse(false, null, 'Failed to update employee: ' . $stmt->error);
        }
        $stmt->close();
        break;
        
    case 'DELETE':
        // Soft delete employee (set is_active to FALSE)
        $input = json_decode(file_get_contents('php://input'), true);
        $staff_id = $input['staff_id'] ?? $_GET['staff_id'] ?? '';
        
        if (empty($staff_id)) {
            sendResponse(false, null, 'Staff ID is required');
            break;
        }
        
        $stmt = $conn->prepare("UPDATE staff SET is_active = FALSE WHERE staff_id = ?");
        $stmt->bind_param("s", $staff_id);
        $stmt->execute();
        
        if ($stmt->affected_rows > 0) {
            sendResponse(true, ['staff_id' => $staff_id, 'deleted' => true]);
        } else {
            sendResponse(false, null, 'Failed to delete employee: ' . $stmt->error);
        }
        $stmt->close();
        break;
        
    default:
        sendResponse(false, null, 'Method not allowed');
}

$conn->close();
?>

