<?php
require_once 'config.php';

$conn = getDBConnection();
$method = $_SERVER['REQUEST_METHOD'];

if ($method !== 'GET') {
    sendResponse(false, null, 'Method not allowed');
}

// Get dashboard statistics
$dashboardData = [];

// 1. Today's Bookings Count
$todayBookingsResult = $conn->query("
    SELECT COUNT(*) as count 
    FROM appointments 
    WHERE DATE(start_time) = CURDATE() 
    AND status IN ('booked', 'checked-in', 'in-service')
");
$todayBookings = $todayBookingsResult->fetch_assoc()['count'] ?? 0;

// 2. Total Bookings Count
$totalBookingsResult = $conn->query("SELECT COUNT(*) as count FROM appointments");
$totalBookings = $totalBookingsResult->fetch_assoc()['count'] ?? 0;

// 3. Total Barbers Count
$totalBarbersResult = $conn->query("SELECT COUNT(*) as count FROM staff WHERE is_active = TRUE");
$totalBarbers = $totalBarbersResult->fetch_assoc()['count'] ?? 0;

// 4. Revenue Today
$revenueResult = $conn->query("
    SELECT COALESCE(SUM(amount + tip_amount), 0) as revenue 
    FROM transactions 
    WHERE DATE(created_at) = CURDATE() 
    AND status = 'completed'
");
$revenueToday = $revenueResult->fetch_assoc()['revenue'] ?? 0;

// 5. Weekly Analytics (last 7 days)
$analyticsResult = $conn->query("
    SELECT 
        DATE(start_time) as date,
        COUNT(*) as count
    FROM appointments
    WHERE start_time >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)
    GROUP BY DATE(start_time)
    ORDER BY date ASC
");
$weeklyData = [];
$days = [];
$dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
$dayCounts = [0, 0, 0, 0, 0, 0, 0];

// Get last 7 days
for ($i = 6; $i >= 0; $i--) {
    $date = date('Y-m-d', strtotime("-$i days"));
    $dayName = $dayNames[date('w', strtotime($date))];
    $days[] = $dayName;
    $weeklyData[$date] = 0;
}

// Map database results
while ($row = $analyticsResult->fetch_assoc()) {
    $date = $row['date'];
    if (isset($weeklyData[$date])) {
        $weeklyData[$date] = (int)$row['count'];
    }
}

// Convert to array format (0-6 for Mon-Sun)
$analyticsValues = array_values($weeklyData);

// 6. Next Client (upcoming appointment)
$nextClientResult = $conn->query("
    SELECT 
        a.appointment_id,
        a.start_time,
        a.end_time,
        c.full_name as customer_name,
        s.name as staff_name,
        sv.name as service_name
    FROM appointments a
    LEFT JOIN customers c ON a.customer_id = c.customer_id
    LEFT JOIN staff s ON a.staff_id = s.staff_id
    LEFT JOIN services sv ON a.service_id = sv.service_id
    WHERE a.start_time >= NOW()
    AND a.status IN ('booked', 'checked-in')
    ORDER BY a.start_time ASC
    LIMIT 1
");
$nextClient = $nextClientResult->fetch_assoc();

// 7. Recent Bookings (last 8)
$recentBookingsResult = $conn->query("
    SELECT 
        a.appointment_id,
        a.start_time,
        a.end_time,
        c.full_name as customer_name,
        s.name as staff_name,
        sv.name as service_name
    FROM appointments a
    LEFT JOIN customers c ON a.customer_id = c.customer_id
    LEFT JOIN staff s ON a.staff_id = s.staff_id
    LEFT JOIN services sv ON a.service_id = sv.service_id
    ORDER BY a.start_time DESC
    LIMIT 8
");
$recentBookings = [];
while ($row = $recentBookingsResult->fetch_assoc()) {
    $recentBookings[] = [
        'appointment_id' => $row['appointment_id'],
        'time' => date('g:i A', strtotime($row['start_time'])),
        'customer' => $row['customer_name'] ?? 'Unknown',
        'service' => $row['service_name'] ?? 'N/A',
        'schedule' => date('g:i A', strtotime($row['start_time'])) . ' - ' . date('g:i A', strtotime($row['end_time'])),
        'employee' => $row['staff_name'] ?? 'N/A',
        'date' => $row['start_time'],
    ];
}

// 8. Top-rated Barbers (active staff, limited to 4)
$topBarbersResult = $conn->query("
    SELECT 
        staff_id,
        name,
        role
    FROM staff
    WHERE is_active = TRUE
    ORDER BY name ASC
    LIMIT 4
");
$topBarbers = [];
while ($row = $topBarbersResult->fetch_assoc()) {
    $topBarbers[] = [
        'staff_id' => $row['staff_id'],
        'name' => $row['name'],
        'role' => $row['role'],
    ];
}

// Format next client data
$formattedNextClient = null;
if ($nextClient) {
    $startTime = strtotime($nextClient['start_time']);
    $formattedNextClient = [
        'customer_name' => $nextClient['customer_name'] ?? 'Unknown',
        'date' => date('F j, Y', $startTime),
        'time' => date('g:i A', $startTime),
    ];
}

// Compile dashboard data
$dashboardData = [
    'stats' => [
        'today_bookings' => (int)$todayBookings,
        'total_bookings' => (int)$totalBookings,
        'total_barbers' => (int)$totalBarbers,
        'revenue_today' => (float)$revenueToday,
    ],
    'analytics' => [
        'days' => $days,
        'values' => $analyticsValues,
    ],
    'next_client' => $formattedNextClient,
    'recent_bookings' => $recentBookings,
    'top_barbers' => $topBarbers,
];

sendResponse(true, $dashboardData);
$conn->close();
?>

