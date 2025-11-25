<?php
require_once 'config.php';

$conn = getDBConnection();
$method = $_SERVER['REQUEST_METHOD'];

switch ($method) {
    case 'GET':
        // Check if requesting a specific appointment by ID
        $appointment_id = $_GET['appointment_id'] ?? '';
        
        if (!empty($appointment_id)) {
            // Get single appointment by ID
            $stmt = $conn->prepare("
                SELECT a.*, c.full_name as customer_name, c.phone as customer_phone, 
                       s.name as staff_name, sv.name as service_name,
                       DATE(a.start_time) as date,
                       TIME(a.start_time) as time
                FROM appointments a
                LEFT JOIN customers c ON a.customer_id = c.customer_id
                LEFT JOIN staff s ON a.staff_id = s.staff_id
                LEFT JOIN services sv ON a.service_id = sv.service_id
                WHERE a.appointment_id = ?
            ");
            $stmt->bind_param("s", $appointment_id);
            $stmt->execute();
            $result = $stmt->get_result();
            
            if ($result && $result->num_rows > 0) {
                $appointment = $result->fetch_assoc();
                // Format date and time
                if (!empty($appointment['date'])) {
                    $dateObj = DateTime::createFromFormat('Y-m-d', $appointment['date']);
                    if ($dateObj) {
                        $appointment['date'] = $dateObj->format('M d, Y');
                    }
                }
                if (!empty($appointment['time'])) {
                    $timeObj = DateTime::createFromFormat('H:i:s', $appointment['time']);
                    if ($timeObj) {
                        $appointment['time'] = $timeObj->format('h:i A');
                    }
                }
                sendResponse(true, $appointment);
            } else {
                sendResponse(false, null, 'Appointment not found');
            }
            $stmt->close();
        } else {
            // Get appointments - filter by customer_id if provided
            $customer_id = $_GET['customer_id'] ?? '';
            $upcoming_only = isset($_GET['upcoming_only']) && $_GET['upcoming_only'] == '1';
            $today = date('Y-m-d 00:00:00');
            
            $query = "
                SELECT a.*, c.full_name as customer_name, c.phone as customer_phone, 
                       s.name as staff_name, sv.name as service_name,
                       sv.description, sv.price as service_price,
                       cat.name as category_name,
                       DATE(a.start_time) as date,
                       TIME(a.start_time) as time
                FROM appointments a
                LEFT JOIN customers c ON a.customer_id = c.customer_id
                LEFT JOIN staff s ON a.staff_id = s.staff_id
                LEFT JOIN services sv ON a.service_id = sv.service_id
                LEFT JOIN service_categories cat ON sv.category_id = cat.category_id
                WHERE 1=1";
            
            // Filter by customer_id if provided (include all statuses including canceled)
            if (!empty($customer_id)) {
                $query .= " AND a.customer_id = ?";
            } else {
                // If no customer_id provided, exclude canceled appointments (for admin view)
                $query .= " AND a.status != 'canceled'";
            }
            
            // Filter for upcoming appointments only (from today onwards)
            if ($upcoming_only) {
                $query .= " AND a.start_time >= ?";
            }
            
            // Order by start_time descending (most recent first) for customer view, ascending for upcoming
            if ($upcoming_only) {
                $query .= " ORDER BY a.start_time ASC";
            } else {
                $query .= " ORDER BY a.start_time DESC";
            }
            
            if (!empty($customer_id)) {
                $stmt = $conn->prepare($query);
                if ($upcoming_only) {
                    $stmt->bind_param("ss", $customer_id, $today);
                } else {
                    $stmt->bind_param("s", $customer_id);
                }
                $stmt->execute();
                $result = $stmt->get_result();
            } else {
                if ($upcoming_only) {
                    $stmt = $conn->prepare($query);
                    $stmt->bind_param("s", $today);
                    $stmt->execute();
                    $result = $stmt->get_result();
                } else {
                    $result = $conn->query($query);
                }
            }
            $appointments = [];
            while ($row = $result->fetch_assoc()) {
                // Format date and time
                if (!empty($row['date'])) {
                    $dateObj = DateTime::createFromFormat('Y-m-d', $row['date']);
                    if ($dateObj) {
                        $row['date'] = $dateObj->format('M d, Y');
                    }
                }
                if (!empty($row['time'])) {
                    $timeObj = DateTime::createFromFormat('H:i:s', $row['time']);
                    if ($timeObj) {
                        $row['time'] = $timeObj->format('h:i A');
                    }
                }
                $appointments[] = $row;
            }
            if ((!empty($customer_id) || $upcoming_only) && isset($stmt)) {
                $stmt->close();
            }
            sendResponse(true, $appointments);
        }
        break;
        
    case 'POST':
        // Create new appointment
        $input = json_decode(file_get_contents('php://input'), true);
        $appointment_id = 'APT' . str_pad(rand(1, 99999), 5, '0', STR_PAD_LEFT);
        
        $stmt = $conn->prepare("INSERT INTO appointments (appointment_id, customer_id, staff_id, service_id, start_time, end_time, status, source) VALUES (?, ?, ?, ?, ?, ?, 'booked', 'web')");
        $stmt->bind_param("ssssss", 
            $appointment_id, 
            $input['customer_id'], 
            $input['staff_id'], 
            $input['service_id'],
            $input['start_time'],
            $input['end_time']
        );
        $stmt->execute();
        
        if ($stmt->affected_rows > 0) {
            sendResponse(true, ['appointment_id' => $appointment_id]);
        } else {
            sendResponse(false, null, 'Failed to create appointment');
        }
        $stmt->close();
        break;
        
    case 'PUT':
        // Update appointment
        $input = json_decode(file_get_contents('php://input'), true);
        $appointment_id = $input['appointment_id'] ?? '';
        
        if (empty($appointment_id)) {
            sendResponse(false, null, 'Appointment ID is required');
            break;
        }
        
        $updates = [];
        $params = [];
        $types = '';
        
        // Handle reschedule: combine date and time into start_time, then calculate end_time
        if (isset($input['date']) && isset($input['time'])) {
            // Combine date and time into DATETIME format
            $start_time = $input['date'] . ' ' . $input['time'];
            
            // Get the appointment's service_id to calculate end_time
            $getAppointmentStmt = $conn->prepare("SELECT service_id FROM appointments WHERE appointment_id = ?");
            $getAppointmentStmt->bind_param("s", $appointment_id);
            $getAppointmentStmt->execute();
            $appointmentResult = $getAppointmentStmt->get_result();
            
            if ($appointmentResult && $appointmentResult->num_rows > 0) {
                $appointment = $appointmentResult->fetch_assoc();
                $service_id = $appointment['service_id'];
                
                // Get service duration
                $getServiceStmt = $conn->prepare("SELECT duration_minutes FROM services WHERE service_id = ?");
                $getServiceStmt->bind_param("s", $service_id);
                $getServiceStmt->execute();
                $serviceResult = $getServiceStmt->get_result();
                
                if ($serviceResult && $serviceResult->num_rows > 0) {
                    $service = $serviceResult->fetch_assoc();
                    $duration_minutes = $service['duration_minutes'] ?? 30; // Default 30 minutes
                    
                    // Calculate end_time by adding duration to start_time
                    $start_datetime = new DateTime($start_time);
                    $start_datetime->modify("+{$duration_minutes} minutes");
                    $end_time = $start_datetime->format('Y-m-d H:i:s');
                    
                    $updates[] = "start_time = ?";
                    $params[] = $start_time;
                    $types .= 's';
                    
                    $updates[] = "end_time = ?";
                    $params[] = $end_time;
                    $types .= 's';
                }
                $getServiceStmt->close();
            }
            $getAppointmentStmt->close();
        }
        
        // Handle other fields (status, notes, customer_id, staff_id, service_id, or direct start_time/end_time)
        $fields = ['status', 'notes', 'start_time', 'end_time', 'customer_id', 'staff_id', 'service_id'];
        foreach ($fields as $field) {
            // Skip if we already handled start_time/end_time from date/time
            if (($field === 'start_time' || $field === 'end_time') && isset($input['date']) && isset($input['time'])) {
                continue;
            }
            
            if (isset($input[$field])) {
                $updates[] = "$field = ?";
                $params[] = $input[$field];
                $types .= 's';
            }
        }
        
        if (empty($updates)) {
            sendResponse(false, null, 'No fields to update');
            break;
        }
        
        $params[] = $appointment_id;
        $types .= 's';
        
        $query = "UPDATE appointments SET " . implode(', ', $updates) . " WHERE appointment_id = ?";
        $stmt = $conn->prepare($query);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        
        if ($stmt->affected_rows >= 0) {
            sendResponse(true, ['appointment_id' => $appointment_id, 'updated' => true]);
        } else {
            sendResponse(false, null, 'Failed to update appointment: ' . $stmt->error);
        }
        $stmt->close();
        break;
        
    default:
        sendResponse(false, null, 'Method not allowed');
}

$conn->close();
?>

