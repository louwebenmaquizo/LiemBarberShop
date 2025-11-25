<?php
require_once 'config.php';

$conn = getDBConnection();
$method = $_SERVER['REQUEST_METHOD'];

switch ($method) {
    case 'GET':
        // Get all active categories
        $query = "SELECT 
                    category_id,
                    name,
                    description,
                    created_at
                  FROM service_categories
                  ORDER BY name ASC";
        
        $result = $conn->query($query);
        $categories = [];
        
        if ($result) {
            while ($row = $result->fetch_assoc()) {
                $categories[] = $row;
            }
            sendResponse(true, $categories);
        } else {
            sendResponse(false, null, 'Error fetching categories: ' . $conn->error);
        }
        break;
        
    default:
        sendResponse(false, null, 'Method not allowed');
}

$conn->close();
?>

