<?php
require_once 'config.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendResponse(false, null, 'Invalid request method');
}

// Get JSON input
$input = json_decode(file_get_contents('php://input'), true);

if (json_last_error() !== JSON_ERROR_NONE) {
    sendResponse(false, null, 'Invalid JSON input: ' . json_last_error_msg());
}

$username = $input['username'] ?? '';
$password = $input['password'] ?? '';

if (empty($username) || empty($password)) {
    sendResponse(false, null, 'Username and password are required');
}

$conn = getDBConnection();

// Query user - check both username and email (supports "Name or Phone" from login screen)
// For exam: compare plain text password directly
$stmt = $conn->prepare("SELECT user_id, username, email, role, is_active, password_hash FROM users WHERE (username = ? OR email = ?) AND is_active = TRUE");
$stmt->bind_param("ss", $username, $username);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows > 0) {
    $user = $result->fetch_assoc();
    
    // For exam: compare plain text password directly
    if ($user['password_hash'] === $password) {
        // Remove password_hash from response
        unset($user['password_hash']);
        sendResponse(true, $user);
    } else {
        sendResponse(false, null, 'Invalid password');
    }
} else {
    sendResponse(false, null, 'User not found or inactive');
}

$stmt->close();
$conn->close();
?>

