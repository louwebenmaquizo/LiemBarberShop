-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Nov 25, 2025 at 04:56 PM
-- Server version: 10.4.27-MariaDB
-- PHP Version: 8.2.0

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `barber`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `update_users_role_constraint` ()   BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE constraint_name VARCHAR(64);
    DECLARE cur CURSOR FOR 
        SELECT CONSTRAINT_NAME 
        FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS 
        WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'users' 
        AND CONSTRAINT_TYPE = 'CHECK';
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO constraint_name;
        IF done THEN
            LEAVE read_loop;
        END IF;
        SET @sql = CONCAT('ALTER TABLE users DROP CHECK ', constraint_name);
        PREPARE stmt FROM @sql;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END LOOP;
    CLOSE cur;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `appointments`
--

CREATE TABLE `appointments` (
  `appointment_id` varchar(10) NOT NULL,
  `customer_id` varchar(10) DEFAULT NULL,
  `staff_id` varchar(10) DEFAULT NULL,
  `service_id` varchar(10) DEFAULT NULL,
  `start_time` datetime NOT NULL,
  `end_time` datetime NOT NULL,
  `status` varchar(20) DEFAULT 'booked' CHECK (`status` in ('booked','checked-in','in-service','completed','canceled','no-show')),
  `source` varchar(20) DEFAULT 'web' CHECK (`source` in ('web','phone','walk-in')),
  `notes` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `appointments`
--

INSERT INTO `appointments` (`appointment_id`, `customer_id`, `staff_id`, `service_id`, `start_time`, `end_time`, `status`, `source`, `notes`, `created_at`, `updated_at`) VALUES
('APT001', 'CUST001', 'ST001', 'SRV001', '2025-11-25 10:40:00', '2025-11-25 10:55:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 03:28:52'),
('APT002', 'CUST002', 'ST002', 'SRV002', '2025-11-26 10:00:00', '2025-11-26 10:45:00', 'booked', 'web', NULL, '2025-11-22 07:23:52', '2025-11-24 02:44:17'),
('APT003', 'CUST003', 'ST003', 'SRV003', '2025-11-27 11:00:00', '2025-11-27 11:15:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 10:52:53'),
('APT004', 'CUST004', 'ST001', 'SRV004', '2025-11-28 12:00:00', '2025-11-28 13:00:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 05:52:00'),
('APT005', 'CUST005', 'ST002', 'SRV001', '2025-11-28 14:00:00', '2025-11-28 14:30:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 05:51:32'),
('APT006', 'CUST006', 'ST004', 'SRV002', '2025-11-26 15:00:00', '2025-11-26 15:45:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 05:58:07'),
('APT007', 'CUST007', 'ST008', 'SRV003', '2025-11-29 12:00:00', '2025-11-29 12:15:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 05:11:26'),
('APT008', 'CUST008', 'ST006', 'SRV004', '2025-12-01 01:00:00', '2025-12-01 02:40:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-25 05:08:00'),
('APT101', 'CUST001', 'ST001', 'SRV001', '2025-11-21 01:00:00', '2025-11-21 02:00:00', 'completed', 'web', NULL, '2025-11-22 07:23:52', '2025-11-24 06:42:47'),
('APT102', 'CUST002', 'ST002', 'SRV002', '2025-11-20 00:00:00', '2025-11-20 00:00:00', 'canceled', 'web', NULL, '2025-11-22 07:23:52', '2025-11-23 14:49:43'),
('APT103', 'CUST003', 'ST003', 'SRV003', '2025-11-19 00:00:00', '2025-11-19 00:00:00', 'canceled', 'web', NULL, '2025-11-22 07:23:52', '2025-11-23 13:34:29'),
('APT21723', 'CUST003', 'ST61842', 'S002', '2026-01-01 14:48:00', '2026-01-01 15:26:00', 'completed', 'web', NULL, '2025-11-24 06:59:48', '2025-11-25 03:31:18'),
('APT27283', 'CUST0010', 'ST006', 'S9907', '2025-11-25 20:30:00', '2025-11-25 20:40:00', 'completed', 'web', NULL, '2025-11-25 12:18:53', '2025-11-25 12:28:31'),
('APT30553', 'CUST003', 'ST008', 'S004', '2025-11-24 15:06:00', '2025-11-25 16:36:00', 'booked', 'web', NULL, '2025-11-24 07:06:45', '2025-11-25 04:23:58'),
('APT70487', 'CUST001', 'ST006', 'SRV003', '2025-11-29 06:34:00', '2025-11-29 06:49:00', 'completed', 'web', NULL, '2025-11-25 03:34:14', '2025-11-25 05:11:50');

-- --------------------------------------------------------

--
-- Stand-in structure for view `appointment_details`
-- (See below for the actual view)
--
CREATE TABLE `appointment_details` (
`appointment_id` varchar(10)
,`start_time` datetime
,`end_time` datetime
,`status` varchar(20)
,`customer_id` varchar(10)
,`customer_name` varchar(100)
,`customer_phone` varchar(15)
,`staff_id` varchar(10)
,`staff_name` varchar(100)
,`service_id` varchar(10)
,`service_name` varchar(100)
,`service_price` decimal(10,2)
,`duration_minutes` int(11)
);

-- --------------------------------------------------------

--
-- Table structure for table `audit_logs`
--

CREATE TABLE `audit_logs` (
  `log_id` int(11) NOT NULL,
  `user_id` char(36) DEFAULT NULL,
  `action` varchar(50) NOT NULL,
  `table_name` varchar(50) DEFAULT NULL,
  `record_id` varchar(50) DEFAULT NULL,
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`old_values`)),
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`new_values`)),
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `customers`
--

CREATE TABLE `customers` (
  `customer_id` varchar(10) NOT NULL,
  `user_id` char(36) DEFAULT NULL,
  `full_name` varchar(100) NOT NULL,
  `phone` varchar(15) NOT NULL,
  `email` varchar(100) DEFAULT NULL,
  `registration_date` date DEFAULT curdate(),
  `date_of_birth` date DEFAULT NULL,
  `gender` varchar(10) DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `customers`
--

INSERT INTO `customers` (`customer_id`, `user_id`, `full_name`, `phone`, `email`, `registration_date`, `date_of_birth`, `gender`, `notes`, `created_at`, `updated_at`) VALUES
('CUST001', '5a53d965-c7c2-11f0-b607-54e1ad8d90ee', 'John Doe', '+84901234567', 'john.customer@email.com', '2024-07-10', NULL, NULL, NULL, '2025-11-22 01:17:33', '2025-11-24 02:23:27'),
('CUST0010', 'e9902c3e-c9f5-11f0-be19-54e1ad8d90ee', 'Liam Lerio', '+49987654321', 'liamlerio@gmail.com', '2025-11-25', '1999-09-30', 'Male', NULL, '2025-11-25 11:57:27', '2025-11-25 11:57:27'),
('CUST002', '5a5acb10-c7c2-11f0-b607-54e1ad8d90ee', 'Alice Johnson', '+84907654321', 'alice@email.com', '2025-02-03', NULL, NULL, NULL, '2025-11-22 01:17:33', '2025-11-24 02:23:01'),
('CUST003', '5a60c575-c7c2-11f0-b607-54e1ad8d90ee', 'Bob Williams', '+84909876543', 'bob@email.com', '2023-11-20', NULL, NULL, NULL, '2025-11-22 01:17:33', '2025-11-24 02:23:43'),
('CUST004', '5a66bcef-c7c2-11f0-b607-54e1ad8d90ee', 'Charlie Brown', '+1987654324', 'charlie@email.com', '2025-11-22', NULL, NULL, NULL, '2025-11-22 07:23:52', '2025-11-22 16:43:20'),
('CUST005', '5a6c7358-c7c2-11f0-b607-54e1ad8d90ee', 'David Lee', '+1987654325', 'david@email.com', '2025-11-22', NULL, NULL, NULL, '2025-11-22 07:23:52', '2025-11-22 16:43:20'),
('CUST006', '5a72c109-c7c2-11f0-b607-54e1ad8d90ee', 'Emma Wilson', '+1987654326', 'emma@email.com', '2025-11-22', NULL, NULL, NULL, '2025-11-22 07:23:52', '2025-11-22 16:43:20'),
('CUST007', '5a79665c-c7c2-11f0-b607-54e1ad8d90ee', 'Frank Miller', '+1987654327', 'frank@email.com', '2025-11-22', NULL, NULL, NULL, '2025-11-22 07:23:52', '2025-11-22 16:43:20'),
('CUST008', '5a8061d2-c7c2-11f0-b607-54e1ad8d90ee', 'Grace Davis', '+1987654328', 'grace@email.com', '2025-11-22', NULL, NULL, NULL, '2025-11-22 07:23:52', '2025-11-22 16:43:20'),
('CUST009', '5a86dd1a-c7c2-11f0-b607-54e1ad8d90ee', 'Henry Taylor', '+1987654329', 'henry@email.com', '2025-11-22', NULL, NULL, NULL, '2025-11-22 07:23:52', '2025-11-22 16:43:20');

-- --------------------------------------------------------

--
-- Stand-in structure for view `daily_revenue_summary`
-- (See below for the actual view)
--
CREATE TABLE `daily_revenue_summary` (
`transaction_date` date
,`transaction_count` bigint(21)
,`total_revenue` decimal(32,2)
,`average_ticket_value` decimal(14,6)
,`total_tips` decimal(32,2)
);

-- --------------------------------------------------------

--
-- Table structure for table `feedback`
--

CREATE TABLE `feedback` (
  `feedback_id` int(11) NOT NULL,
  `appointment_id` varchar(10) DEFAULT NULL,
  `customer_id` varchar(10) DEFAULT NULL,
  `rating` int(11) NOT NULL CHECK (`rating` >= 1 and `rating` <= 5),
  `comments` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `feedback`
--

INSERT INTO `feedback` (`feedback_id`, `appointment_id`, `customer_id`, `rating`, `comments`, `created_at`) VALUES
(4, 'APT27283', 'CUST0010', 5, 'goods', '2025-11-25 12:47:03');

-- --------------------------------------------------------

--
-- Table structure for table `queue_entries`
--

CREATE TABLE `queue_entries` (
  `queue_id` int(11) NOT NULL,
  `customer_id` varchar(10) DEFAULT NULL,
  `customer_name` varchar(100) DEFAULT NULL,
  `phone_number` varchar(15) DEFAULT NULL,
  `arrival_time` timestamp NOT NULL DEFAULT current_timestamp(),
  `estimated_wait_minutes` int(11) DEFAULT NULL,
  `assigned_staff_id` varchar(10) DEFAULT NULL,
  `status` varchar(20) DEFAULT 'waiting' CHECK (`status` in ('waiting','in-service','completed','canceled')),
  `service_required` varchar(100) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `services`
--

CREATE TABLE `services` (
  `service_id` varchar(10) NOT NULL,
  `name` varchar(100) NOT NULL,
  `category_id` varchar(10) DEFAULT NULL,
  `duration_minutes` int(11) NOT NULL,
  `price` decimal(10,2) NOT NULL,
  `cost` decimal(10,2) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `services`
--

INSERT INTO `services` (`service_id`, `name`, `category_id`, `duration_minutes`, `price`, `cost`, `description`, `is_active`, `created_at`) VALUES
('S001', 'Haircut - Standard', 'CAT001', 30, '120000.00', NULL, NULL, 1, '2025-11-22 01:17:33'),
('S002', 'Shaving Pubic', 'CAT001', 38, '50000.00', NULL, '', 1, '2025-11-22 01:17:33'),
('S003', 'Haircut + Shave', 'CAT001', 45, '160000.00', NULL, NULL, 1, '2025-11-22 01:17:33'),
('S004', 'Hair Coloringg', 'CAT003', 90, '600000.00', NULL, '', 1, '2025-11-22 01:17:33'),
('S1705', 'Pubic Cut', 'CAT001', 50, '10.00', NULL, 'pahshsjs', 0, '2025-11-23 14:16:16'),
('S9907', 'Hiiir Tritmint', 'CAT001', 10, '50.00', NULL, '', 1, '2025-11-25 12:14:07'),
('SRV001', 'Haircut', 'CAT001', 30, '50.00', NULL, 'Standard haircut', 1, '2025-11-22 07:23:52'),
('SRV002', 'Haircut & Styling', 'CAT001', 45, '40.00', NULL, 'Haircut with styling', 1, '2025-11-22 07:23:52'),
('SRV003', 'Beard Trim', 'CAT003', 15, '15.00', NULL, 'Beard trimming service', 1, '2025-11-22 07:23:52'),
('SRV004', 'Full Service Fuck', 'CAT002', 100, '600.00', NULL, 'Complete grooming package', 0, '2025-11-22 07:23:52');

-- --------------------------------------------------------

--
-- Table structure for table `service_categories`
--

CREATE TABLE `service_categories` (
  `category_id` varchar(10) NOT NULL,
  `name` varchar(100) NOT NULL,
  `description` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `service_categories`
--

INSERT INTO `service_categories` (`category_id`, `name`, `description`, `created_at`) VALUES
('CAT001', 'Haircut', NULL, '2025-11-22 01:17:33'),
('CAT002', 'Styling', NULL, '2025-11-22 01:17:33'),
('CAT003', 'Beard', NULL, '2025-11-22 01:17:33');

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `staff_id` varchar(10) NOT NULL,
  `user_id` char(36) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `phone` varchar(15) DEFAULT NULL,
  `email` varchar(100) DEFAULT NULL,
  `role` varchar(50) NOT NULL,
  `skills` text DEFAULT NULL,
  `pay_rate` decimal(10,2) DEFAULT NULL,
  `commission_rate` decimal(5,3) DEFAULT 0.000,
  `is_active` tinyint(1) DEFAULT 1,
  `profile_photo` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `staff`
--

INSERT INTO `staff` (`staff_id`, `user_id`, `name`, `phone`, `email`, `role`, `skills`, `pay_rate`, `commission_rate`, `is_active`, `profile_photo`, `created_at`, `updated_at`) VALUES
('ST000', '3c610409-c745-11f0-b6be-54e1ad8d90ee', 'Hi Admin WTF', NULL, NULL, 'Admin', NULL, NULL, '0.000', 1, NULL, '2025-11-22 01:47:42', '2025-11-22 18:38:07'),
('ST001', NULL, 'Mike Smith', NULL, NULL, 'Barber', NULL, NULL, '0.100', 1, NULL, '2025-11-22 01:17:33', '2025-11-22 07:23:52'),
('ST002', NULL, 'John Doe', NULL, NULL, 'Barber', NULL, NULL, '0.120', 1, NULL, '2025-11-22 01:17:33', '2025-11-22 07:23:52'),
('ST003', NULL, 'Sarah Johnson', NULL, NULL, 'Reception', NULL, NULL, '0.000', 1, NULL, '2025-11-22 01:17:33', '2025-11-22 07:23:52'),
('ST004', NULL, 'Tom Wilson', '+1234567893', 'tom@liembarber.com', 'Barber', NULL, NULL, '0.000', 1, NULL, '2025-11-22 07:21:16', '2025-11-22 07:23:52'),
('ST005', NULL, 'Emily Davis', '+1234567894', 'emily@liembarber.com', 'Barber', NULL, '50.00', '0.000', 1, NULL, '2025-11-22 07:21:16', '2025-11-23 09:37:38'),
('ST006', NULL, 'Chris Nigga', '09108310572', 'chris@liembarber.com', 'Barber', NULL, '5000000.00', '0.000', 1, NULL, '2025-11-22 07:21:16', '2025-11-23 14:41:08'),
('ST007', NULL, 'Lisa Anderson', '+1234567896', 'lisa@liembarber.com', 'Barber', NULL, NULL, '0.000', 1, NULL, '2025-11-22 07:21:16', '2025-11-22 07:23:52'),
('ST008', NULL, 'David Martinez', '+1234567897', 'david@liembarber.com', 'Barber', NULL, NULL, '0.000', 1, NULL, '2025-11-22 07:21:16', '2025-11-22 07:23:52'),
('ST46402', NULL, 'Mae Lamion', '09987653421', 'mae@gmail.com', 'Barber', NULL, '200.00', '0.000', 1, NULL, '2025-11-25 12:08:34', '2025-11-25 12:08:34'),
('ST50062', NULL, 'Salomi Salvi', '09123456789', 'hehe@gmail.cok', 'Manager', NULL, '500.00', '0.000', 1, NULL, '2025-11-23 14:27:36', '2025-11-25 11:30:48'),
('ST61842', NULL, 'Zuck Madexk', '09123456789', 'd@email.com', 'Barber', NULL, '500.00', '0.000', 0, NULL, '2025-11-23 14:46:53', '2025-11-25 12:10:53');

-- --------------------------------------------------------

--
-- Stand-in structure for view `staff_performance`
-- (See below for the actual view)
--
CREATE TABLE `staff_performance` (
`staff_id` varchar(10)
,`staff_name` varchar(100)
,`total_appointments` bigint(21)
,`completed_appointments` bigint(21)
,`total_revenue` decimal(32,2)
,`avg_service_minutes` decimal(24,4)
);

-- --------------------------------------------------------

--
-- Table structure for table `transactions`
--

CREATE TABLE `transactions` (
  `transaction_id` varchar(10) NOT NULL,
  `appointment_id` varchar(10) DEFAULT NULL,
  `customer_id` varchar(10) DEFAULT NULL,
  `amount` decimal(10,2) NOT NULL,
  `payment_method` varchar(20) NOT NULL,
  `tip_amount` decimal(10,2) DEFAULT 0.00,
  `tax_amount` decimal(10,2) DEFAULT 0.00,
  `staff_id` varchar(10) DEFAULT NULL,
  `status` varchar(20) DEFAULT 'completed',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `transactions`
--

INSERT INTO `transactions` (`transaction_id`, `appointment_id`, `customer_id`, `amount`, `payment_method`, `tip_amount`, `tax_amount`, `staff_id`, `status`, `created_at`) VALUES
('TRAN0001', 'APT006', 'CUST006', '40.00', 'cash', '0.00', '0.00', 'ST004', 'completed', '2025-11-25 05:58:07'),
('TRAN0002', 'APT003', 'CUST003', '15.00', 'cash', '0.00', '0.00', 'ST003', 'completed', '2025-11-25 10:52:53'),
('TRAN0003', 'APT27283', 'CUST0010', '50.00', 'cash', '0.00', '0.00', 'ST006', 'completed', '2025-11-25 12:28:31');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `user_id` char(36) NOT NULL DEFAULT uuid(),
  `username` varchar(50) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` varchar(20) NOT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`user_id`, `username`, `email`, `password_hash`, `role`, `is_active`, `created_at`, `updated_at`) VALUES
('3c610409-c745-11f0-b6be-54e1ad8d90ee', 'admin', 'admin@admin.com', 'password', 'admin', 1, '2025-11-22 01:47:42', '2025-11-22 05:43:38'),
('5a53d965-c7c2-11f0-b607-54e1ad8d90ee', 'johndoe', 'john.customer@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a5acb10-c7c2-11f0-b607-54e1ad8d90ee', 'alicejohnson', 'alice@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a60c575-c7c2-11f0-b607-54e1ad8d90ee', 'bobwilliams', 'bob@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a66bcef-c7c2-11f0-b607-54e1ad8d90ee', 'charliebrown', 'charlie@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a6c7358-c7c2-11f0-b607-54e1ad8d90ee', 'davidlee', 'david@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a72c109-c7c2-11f0-b607-54e1ad8d90ee', 'emmawilson', 'emma@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a79665c-c7c2-11f0-b607-54e1ad8d90ee', 'frankmiller', 'frank@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a8061d2-c7c2-11f0-b607-54e1ad8d90ee', 'gracedavis', 'grace@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('5a86dd1a-c7c2-11f0-b607-54e1ad8d90ee', 'henrytaylor', 'henry@email.com', 'password', 'customer', 1, '2025-11-22 16:43:20', '2025-11-22 16:43:20'),
('e9902c3e-c9f5-11f0-be19-54e1ad8d90ee', 'liamlerio', 'liamlerio@gmail.com', 'qwerty', 'customer', 1, '2025-11-25 11:57:27', '2025-11-25 11:57:27');

-- --------------------------------------------------------

--
-- Structure for view `appointment_details`
--
DROP TABLE IF EXISTS `appointment_details`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `appointment_details`  AS SELECT `a`.`appointment_id` AS `appointment_id`, `a`.`start_time` AS `start_time`, `a`.`end_time` AS `end_time`, `a`.`status` AS `status`, `c`.`customer_id` AS `customer_id`, `c`.`full_name` AS `customer_name`, `c`.`phone` AS `customer_phone`, `s`.`staff_id` AS `staff_id`, `s`.`name` AS `staff_name`, `sv`.`service_id` AS `service_id`, `sv`.`name` AS `service_name`, `sv`.`price` AS `service_price`, `sv`.`duration_minutes` AS `duration_minutes` FROM (((`appointments` `a` join `customers` `c` on(`a`.`customer_id` = `c`.`customer_id`)) join `staff` `s` on(`a`.`staff_id` = `s`.`staff_id`)) join `services` `sv` on(`a`.`service_id` = `sv`.`service_id`))  ;

-- --------------------------------------------------------

--
-- Structure for view `daily_revenue_summary`
--
DROP TABLE IF EXISTS `daily_revenue_summary`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `daily_revenue_summary`  AS SELECT cast(`transactions`.`created_at` as date) AS `transaction_date`, count(0) AS `transaction_count`, sum(`transactions`.`amount`) AS `total_revenue`, avg(`transactions`.`amount`) AS `average_ticket_value`, sum(`transactions`.`tip_amount`) AS `total_tips` FROM `transactions` WHERE `transactions`.`status` = 'completed' GROUP BY cast(`transactions`.`created_at` as date)  ;

-- --------------------------------------------------------

--
-- Structure for view `staff_performance`
--
DROP TABLE IF EXISTS `staff_performance`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `staff_performance`  AS SELECT `s`.`staff_id` AS `staff_id`, `s`.`name` AS `staff_name`, count(`a`.`appointment_id`) AS `total_appointments`, count(case when `a`.`status` = 'completed' then 1 end) AS `completed_appointments`, sum(`t`.`amount`) AS `total_revenue`, avg(case when `a`.`status` = 'completed' then timestampdiff(MINUTE,`a`.`start_time`,`a`.`end_time`) end) AS `avg_service_minutes` FROM ((`staff` `s` left join `appointments` `a` on(`s`.`staff_id` = `a`.`staff_id`)) left join `transactions` `t` on(`a`.`appointment_id` = `t`.`appointment_id`)) GROUP BY `s`.`staff_id`, `s`.`name``name`  ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `appointments`
--
ALTER TABLE `appointments`
  ADD PRIMARY KEY (`appointment_id`),
  ADD KEY `service_id` (`service_id`),
  ADD KEY `idx_appointments_customer_id` (`customer_id`),
  ADD KEY `idx_appointments_staff_id` (`staff_id`),
  ADD KEY `idx_appointments_date` (`start_time`),
  ADD KEY `idx_appointments_status` (`status`);

--
-- Indexes for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD PRIMARY KEY (`log_id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `customers`
--
ALTER TABLE `customers`
  ADD PRIMARY KEY (`customer_id`),
  ADD KEY `idx_customers_phone` (`phone`),
  ADD KEY `idx_customers_email` (`email`),
  ADD KEY `idx_customers_user_id` (`user_id`);

--
-- Indexes for table `feedback`
--
ALTER TABLE `feedback`
  ADD PRIMARY KEY (`feedback_id`),
  ADD KEY `appointment_id` (`appointment_id`),
  ADD KEY `customer_id` (`customer_id`);

--
-- Indexes for table `queue_entries`
--
ALTER TABLE `queue_entries`
  ADD PRIMARY KEY (`queue_id`),
  ADD KEY `customer_id` (`customer_id`),
  ADD KEY `assigned_staff_id` (`assigned_staff_id`),
  ADD KEY `idx_queue_status` (`status`);

--
-- Indexes for table `services`
--
ALTER TABLE `services`
  ADD PRIMARY KEY (`service_id`),
  ADD KEY `category_id` (`category_id`);

--
-- Indexes for table `service_categories`
--
ALTER TABLE `service_categories`
  ADD PRIMARY KEY (`category_id`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`staff_id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `transactions`
--
ALTER TABLE `transactions`
  ADD PRIMARY KEY (`transaction_id`),
  ADD KEY `appointment_id` (`appointment_id`),
  ADD KEY `staff_id` (`staff_id`),
  ADD KEY `idx_transactions_customer_id` (`customer_id`),
  ADD KEY `idx_transactions_date` (`created_at`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `username` (`username`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `audit_logs`
--
ALTER TABLE `audit_logs`
  MODIFY `log_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `feedback`
--
ALTER TABLE `feedback`
  MODIFY `feedback_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `queue_entries`
--
ALTER TABLE `queue_entries`
  MODIFY `queue_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `appointments`
--
ALTER TABLE `appointments`
  ADD CONSTRAINT `appointments_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `appointments_ibfk_2` FOREIGN KEY (`staff_id`) REFERENCES `staff` (`staff_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `appointments_ibfk_3` FOREIGN KEY (`service_id`) REFERENCES `services` (`service_id`) ON DELETE SET NULL;

--
-- Constraints for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD CONSTRAINT `audit_logs_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `customers`
--
ALTER TABLE `customers`
  ADD CONSTRAINT `fk_customers_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `feedback`
--
ALTER TABLE `feedback`
  ADD CONSTRAINT `feedback_ibfk_1` FOREIGN KEY (`appointment_id`) REFERENCES `appointments` (`appointment_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `feedback_ibfk_2` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`) ON DELETE CASCADE;

--
-- Constraints for table `queue_entries`
--
ALTER TABLE `queue_entries`
  ADD CONSTRAINT `queue_entries_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `queue_entries_ibfk_2` FOREIGN KEY (`assigned_staff_id`) REFERENCES `staff` (`staff_id`) ON DELETE SET NULL;

--
-- Constraints for table `services`
--
ALTER TABLE `services`
  ADD CONSTRAINT `services_ibfk_1` FOREIGN KEY (`category_id`) REFERENCES `service_categories` (`category_id`) ON DELETE SET NULL;

--
-- Constraints for table `staff`
--
ALTER TABLE `staff`
  ADD CONSTRAINT `staff_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE SET NULL;

--
-- Constraints for table `transactions`
--
ALTER TABLE `transactions`
  ADD CONSTRAINT `transactions_ibfk_1` FOREIGN KEY (`appointment_id`) REFERENCES `appointments` (`appointment_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `transactions_ibfk_2` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `transactions_ibfk_3` FOREIGN KEY (`staff_id`) REFERENCES `staff` (`staff_id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
