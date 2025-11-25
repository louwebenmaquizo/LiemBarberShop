<?php
// Test file to verify API is working
require_once 'config.php';

echo json_encode([
    'success' => true,
    'message' => 'API is working!',
    'timestamp' => date('Y-m-d H:i:s')
]);
?>

