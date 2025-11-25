<?php
// Enable error reporting for debugging (disable in production)
error_reporting(E_ALL);
ini_set('display_errors', 1);

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

// Handle preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

// Check if config.php exists
if (!file_exists('config.php')) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => 'Configuration file not found',
        'error' => 'config.php is missing. Please create it with database credentials.'
    ]);
    exit();
}

require_once 'config.php';

// Check if database constants are defined
if (!defined('DB_HOST') || !defined('DB_USER') || !defined('DB_PASS') || !defined('DB_NAME')) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => 'Database configuration incomplete',
        'error' => 'config.php must define DB_HOST, DB_USER, DB_PASS, and DB_NAME'
    ]);
    exit();
}

try {
    $conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
    
    if ($conn->connect_error) {
        throw new Exception("Connection failed: " . $conn->connect_error);
    }
    
    // Only handle POST requests for registration
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
        throw new Exception("Only POST method is allowed");
    }
    
    // Get JSON data from request body
    $rawInput = file_get_contents('php://input');
    $data = json_decode($rawInput, true);
    
    if (!$data) {
        $jsonError = json_last_error_msg();
        throw new Exception("Invalid JSON data: " . $jsonError . " | Raw input: " . substr($rawInput, 0, 200));
    }
    
    // Validate required fields
    if (empty($data['full_name'])) {
        throw new Exception("Full name is required");
    }
    if (empty($data['email'])) {
        throw new Exception("Email is required");
    }
    if (empty($data['phone'])) {
        throw new Exception("Phone number is required");
    }
    if (empty($data['password'])) {
        throw new Exception("Password is required");
    }
    if (strlen($data['password']) < 6) {
        throw new Exception("Password must be at least 6 characters");
    }
    
    // Escape and prepare data
    $fullName = $conn->real_escape_string(trim($data['full_name']));
    $email = $conn->real_escape_string(trim($data['email']));
    $phone = $conn->real_escape_string(trim($data['phone']));
    $password = $data['password'];
    
    // Optional fields
    $gender = isset($data['gender']) && !empty($data['gender']) 
        ? $conn->real_escape_string(trim($data['gender'])) 
        : null;
    $dateOfBirth = isset($data['date_of_birth']) && !empty($data['date_of_birth']) 
        ? $conn->real_escape_string(trim($data['date_of_birth'])) 
        : null;
    
    // Check if email already exists in users table
    $checkEmailSql = "SELECT user_id FROM users WHERE email = '$email'";
    $emailResult = $conn->query($checkEmailSql);
    if ($emailResult && $emailResult->num_rows > 0) {
        throw new Exception("Email already exists");
    }
    
    // Check if phone already exists in customers table
    $checkPhoneSql = "SELECT customer_id FROM customers WHERE phone = '$phone'";
    $phoneResult = $conn->query($checkPhoneSql);
    if ($phoneResult && $phoneResult->num_rows > 0) {
        throw new Exception("Phone number already exists");
    }
    
    // Start transaction
    $conn->begin_transaction();
    
    try {
        // Store password as plain text (no encryption)
        $passwordPlain = $conn->real_escape_string($password);
        
        // Create username from email (before @ symbol)
        $baseUsername = explode('@', $email)[0];
        $username = $baseUsername;
        
        // Ensure username is unique (append number if exists)
        $usernameCounter = 1;
        while (true) {
            $usernameEscaped = $conn->real_escape_string($username);
            $checkUsernameSql = "SELECT user_id FROM users WHERE username = '$usernameEscaped'";
            $usernameResult = $conn->query($checkUsernameSql);
            if ($usernameResult && $usernameResult->num_rows == 0) {
                break; // Username is available
            }
            $username = $baseUsername . $usernameCounter;
            $usernameCounter++;
            if ($usernameCounter > 999) {
                throw new Exception("Unable to generate unique username");
            }
        }
        $username = $conn->real_escape_string($username);
        
        // Insert into users table (MySQL will generate UUID for user_id)
        // Store password as plain text
        $insertUserSql = "INSERT INTO users (username, email, password_hash, role, is_active) 
                         VALUES ('$username', '$email', '$passwordPlain', 'customer', 1)";
        
        if (!$conn->query($insertUserSql)) {
            throw new Exception("Failed to create user account: " . $conn->error);
        }
        
        // Get the generated user_id (UUID)
        $userIdResult = $conn->query("SELECT user_id FROM users WHERE username = '$username'");
        if (!$userIdResult || $userIdResult->num_rows == 0) {
            throw new Exception("Failed to retrieve created user ID");
        }
        $userRow = $userIdResult->fetch_assoc();
        $userId = $userRow['user_id'];
        
        // Generate customer_id (format: CUST0001, CUST0002, etc.)
        // Get the highest existing customer_id number
        $getMaxIdSql = "SELECT customer_id FROM customers WHERE customer_id LIKE 'CUST%' ORDER BY customer_id DESC LIMIT 1";
        $maxIdResult = $conn->query($getMaxIdSql);
        $customerIdNumber = 1;
        
        if ($maxIdResult && $maxIdResult->num_rows > 0) {
            $row = $maxIdResult->fetch_assoc();
            $lastCustomerId = $row['customer_id'];
            $customerIdNumber = intval(substr($lastCustomerId, 4)) + 1;
        }
        
        $customerId = 'CUST' . str_pad($customerIdNumber, 4, '0', STR_PAD_LEFT);
        
        // Build customer insert SQL
        $customerFields = ['customer_id', 'user_id', 'full_name', 'phone', 'email'];
        $customerValues = ["'$customerId'", "'$userId'", "'$fullName'", "'$phone'", "'$email'"];
        
        // Add optional fields
        if ($gender !== null) {
            $customerFields[] = 'gender';
            $customerValues[] = "'$gender'";
        }
        
        if ($dateOfBirth !== null) {
            $customerFields[] = 'date_of_birth';
            $customerValues[] = "'$dateOfBirth'";
        }
        
        $insertCustomerSql = "INSERT INTO customers (" . implode(', ', $customerFields) . ") 
                             VALUES (" . implode(', ', $customerValues) . ")";
        
        if (!$conn->query($insertCustomerSql)) {
            throw new Exception("Failed to create customer record: " . $conn->error);
        }
        
        // Commit transaction
        $conn->commit();
        
        // Return success response
        echo json_encode([
            'success' => true,
            'message' => 'Registration successful',
            'data' => [
                'customer_id' => $customerId,
                'user_id' => $userId,
                'full_name' => $fullName,
                'email' => $email,
                'phone' => $phone
            ]
        ]);
        
    } catch (Exception $e) {
        // Rollback transaction on error
        $conn->rollback();
        throw $e;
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

