<?php
require_once 'config.php';

$conn = getDBConnection();
$method = $_SERVER['REQUEST_METHOD'];

switch ($method) {
    case 'GET':
        // Get all customers
        $result = $conn->query("SELECT * FROM customers ORDER BY created_at DESC");
        $customers = [];
        while ($row = $result->fetch_assoc()) {
            $customers[] = $row;
        }
        sendResponse(true, $customers);
        break;
        
    case 'POST':
        // Create new customer
        $input = json_decode(file_get_contents('php://input'), true);
        $customer_id = 'CUST' . str_pad(rand(1, 99999), 5, '0', STR_PAD_LEFT);
        
        $stmt = $conn->prepare("INSERT INTO customers (customer_id, full_name, phone, email, registration_date) VALUES (?, ?, ?, ?, CURRENT_DATE)");
        $stmt->bind_param("ssss", $customer_id, $input['full_name'], $input['phone'], $input['email']);
        $stmt->execute();
        
        if ($stmt->affected_rows > 0) {
            sendResponse(true, ['customer_id' => $customer_id]);
        } else {
            sendResponse(false, null, 'Failed to create customer');
        }
        $stmt->close();
        break;
}

$conn->close();
?>

