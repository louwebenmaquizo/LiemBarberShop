<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

// Handle preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

require_once 'config.php';

try {
    $conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
    
    if ($conn->connect_error) {
        throw new Exception("Connection failed: " . $conn->connect_error);
    }
    
    $method = $_SERVER['REQUEST_METHOD'];
    
    switch ($method) {
        case 'GET':
            // Check if include_inactive parameter is set
            $includeInactive = isset($_GET['include_inactive']) && 
                               ($_GET['include_inactive'] == '1' || 
                                $_GET['include_inactive'] == 'true' || 
                                $_GET['include_inactive'] == 'yes');
            
            // Check if getting a specific service by ID
            if (isset($_GET['service_id'])) {
                $serviceId = $conn->real_escape_string($_GET['service_id']);
                $sql = "SELECT s.*, sc.name as category_name 
                        FROM services s 
                        LEFT JOIN service_categories sc ON s.category_id = sc.category_id 
                        WHERE s.service_id = '$serviceId'";
            } else {
                // Build query based on include_inactive parameter
                if ($includeInactive) {
                    // Return all services (active and inactive)
                    $sql = "SELECT s.*, sc.name as category_name 
                            FROM services s 
                            LEFT JOIN service_categories sc ON s.category_id = sc.category_id 
                            ORDER BY s.name";
                } else {
                    // Return only active services (default behavior for backward compatibility)
                    $sql = "SELECT s.*, sc.name as category_name 
                            FROM services s 
                            LEFT JOIN service_categories sc ON s.category_id = sc.category_id 
                            WHERE s.is_active = 1 
                            ORDER BY s.name";
                }
            }
            
            $result = $conn->query($sql);
            
            if ($result) {
                if (isset($_GET['service_id'])) {
                    // Return single service
                    $service = $result->fetch_assoc();
                    if ($service) {
                        echo json_encode([
                            'success' => true,
                            'data' => $service
                        ]);
                    } else {
                        echo json_encode([
                            'success' => false,
                            'message' => 'Service not found'
                        ]);
                    }
                } else {
                    // Return list of services
                    $services = [];
                    while ($row = $result->fetch_assoc()) {
                        $services[] = $row;
                    }
                    
                    echo json_encode([
                        'success' => true,
                        'data' => $services
                    ]);
                }
            } else {
                throw new Exception("Query failed: " . $conn->error);
            }
            break;
            
        case 'POST':
            // Create new service
            $data = json_decode(file_get_contents('php://input'), true);
            
            $name = $conn->real_escape_string($data['name'] ?? '');
            $categoryId = isset($data['category_id']) ? $conn->real_escape_string($data['category_id']) : 'NULL';
            $duration = intval($data['duration_minutes'] ?? 0);
            $price = floatval($data['price'] ?? 0);
            $cost = isset($data['cost']) && $data['cost'] !== null ? floatval($data['cost']) : 'NULL';
            $description = isset($data['description']) ? $conn->real_escape_string($data['description']) : 'NULL';
            $isActive = isset($data['is_active']) ? intval($data['is_active']) : 1;
            
            // Generate service_id (you may want to use a better ID generation method)
            $serviceId = 'S' . str_pad(rand(1, 9999), 4, '0', STR_PAD_LEFT);
            
            $sql = "INSERT INTO services (service_id, name, category_id, duration_minutes, price, cost, description, is_active) 
                    VALUES ('$serviceId', '$name', " . ($categoryId !== 'NULL' ? "'$categoryId'" : 'NULL') . ", $duration, $price, " . 
                    ($cost !== 'NULL' ? $cost : 'NULL') . ", " . ($description !== 'NULL' ? "'$description'" : 'NULL') . ", $isActive)";
            
            if ($conn->query($sql)) {
                echo json_encode([
                    'success' => true,
                    'message' => 'Service created successfully',
                    'data' => ['service_id' => $serviceId]
                ]);
            } else {
                throw new Exception("Insert failed: " . $conn->error);
            }
            break;
            
        case 'PUT':
            // Update service
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['service_id'])) {
                throw new Exception("service_id is required");
            }
            
            $serviceId = $conn->real_escape_string($data['service_id']);
            $updates = [];
            
            if (isset($data['name'])) {
                $updates[] = "name = '" . $conn->real_escape_string($data['name']) . "'";
            }
            if (isset($data['category_id'])) {
                $updates[] = "category_id = '" . $conn->real_escape_string($data['category_id']) . "'";
            }
            if (isset($data['duration_minutes'])) {
                $updates[] = "duration_minutes = " . intval($data['duration_minutes']);
            }
            if (isset($data['price'])) {
                $updates[] = "price = " . floatval($data['price']);
            }
            if (isset($data['cost'])) {
                $updates[] = "cost = " . ($data['cost'] !== null ? floatval($data['cost']) : 'NULL');
            }
            if (isset($data['description'])) {
                $updates[] = "description = '" . $conn->real_escape_string($data['description']) . "'";
            }
            if (isset($data['is_active'])) {
                $updates[] = "is_active = " . intval($data['is_active']);
            }
            
            if (empty($updates)) {
                throw new Exception("No fields to update");
            }
            
            $sql = "UPDATE services SET " . implode(', ', $updates) . " WHERE service_id = '$serviceId'";
            
            if ($conn->query($sql)) {
                echo json_encode([
                    'success' => true,
                    'message' => 'Service updated successfully'
                ]);
            } else {
                throw new Exception("Update failed: " . $conn->error);
            }
            break;
            
        case 'DELETE':
            // Soft delete (set is_active to 0) or hard delete
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['service_id'])) {
                throw new Exception("service_id is required");
            }
            
            $serviceId = $conn->real_escape_string($data['service_id']);
            
            // Soft delete (set is_active to 0)
            $sql = "UPDATE services SET is_active = 0 WHERE service_id = '$serviceId'";
            
            if ($conn->query($sql)) {
                echo json_encode([
                    'success' => true,
                    'message' => 'Service deleted successfully'
                ]);
            } else {
                throw new Exception("Delete failed: " . $conn->error);
            }
            break;
            
        default:
            throw new Exception("Method not allowed");
    }
    
    $conn->close();
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage(),
        'error' => $e->getMessage()
    ]);
}
?>

