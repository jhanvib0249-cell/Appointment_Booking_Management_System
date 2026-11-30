use abms;

INSERT INTO users
(user_id, full_name, email, phone, password_hash, role)
VALUES
(1, 'Rahul Sharma', 'rahul@gmail.com', '9876543210',
 'sample_hash_customer_1', 'customer'),

(2, 'Dr. Priya Mehta', 'priya@gmail.com', '9876543211',
 'sample_hash_provider_1', 'provider'),

(3, 'Dr. Amit Patel', 'amit@gmail.com', '9876543212',
 'sample_hash_provider_2', 'provider'),

(4, 'Admin User', 'admin@gmail.com', '9876543213',
 'sample_hash_admin', 'admin'),

(5, 'Neha Shah', 'neha@gmail.com', '9876543214',
 'sample_hash_customer_2', 'customer');

 -- SAMPLE SERVICES

INSERT INTO services
(service_id, service_name, description, duration_minutes, price)
VALUES
(1, 'General Consultation',
 'General health consultation with a professional.',
 30, 500.00),

(2, 'Dental Checkup',
 'Routine dental examination and consultation.',
 45, 800.00),

(3, 'Eye Examination',
 'Basic eye examination and vision assessment.',
 30, 600.00);

 -- SAMPLE PROVIDERS

INSERT INTO providers
(provider_id, user_id, specialization, qualification,
 experience_years, bio, verification_status)
VALUES
(1, 2, 'General Physician', 'MBBS',
 8, 'Experienced general physician.',
 'verified'),

(2, 3, 'Dentist', 'BDS',
 5, 'Dental care and consultation specialist.',
 'verified');

 -- PROVIDER SERVICE MAPPING

INSERT INTO provider_services
(provider_id, service_id)
VALUES
(1, 1),
(2, 2);


-- =========================================
-- 1. AVAILABILITY RULES
-- =========================================

INSERT INTO availability_rules
(provider_id, rule_type, day_of_week,
 start_time, end_time, break_start, break_end)
VALUES
(1, 'weekly', 2, '09:00:00', '17:00:00',
 '13:00:00', '14:00:00'),

(2, 'weekly', 2, '09:00:00', '17:00:00',
 '13:00:00', '14:00:00');


-- =========================================
-- 2. TIME SLOTS
-- =========================================

INSERT INTO time_slots
(slot_id, provider_id, service_id,
 start_datetime, end_datetime, status)
VALUES
(1, 1, 1, '2026-12-01 10:00:00',
 '2026-12-01 10:30:00', 'booked'),

(2, 1, 1, '2026-12-01 11:00:00',
 '2026-12-01 11:30:00', 'available'),

(3, 2, 2, '2026-12-01 10:00:00',
 '2026-12-01 10:45:00', 'booked'),

(4, 2, 2, '2026-12-01 11:00:00',
 '2026-12-01 11:45:00', 'available');


-- =========================================
-- 3. APPOINTMENTS
-- =========================================

INSERT INTO appointments
(appointment_id, booking_reference,
 customer_id, provider_id, service_id,
 slot_id, status, booking_source, customer_notes)
VALUES
(1, 'APT-2026-0001',
 1, 1, 1, 1, 'confirmed', 'web',
 'First general consultation'),

(2, 'APT-2026-0002',
 5, 2, 2, 3, 'confirmed', 'web',
 'Routine dental checkup');


-- =========================================
-- 4. WAITING LIST
-- =========================================

INSERT INTO waiting_list
(customer_id, provider_id, service_id,
 preferred_date, preferred_time_start,
 preferred_time_end, queue_position, status)
VALUES
(5, 1, 1, '2026-12-01',
 '10:00:00', '12:00:00', 1, 'waiting');


-- =========================================
-- 5. NOTIFICATIONS
-- =========================================

INSERT INTO notifications
(user_id, appointment_id, notification_type,
 channel, title, message, status, scheduled_at, sent_at)
VALUES

(1, 1, 'booking_confirmation',
 'in_app',
 'Appointment Confirmed',
 'Your general consultation appointment has been confirmed.',
 'sent',
 '2026-11-30 15:00:00',
 '2026-11-30 15:00:00'),

(5, 2, 'booking_confirmation',
 'email',
 'Dental Appointment Confirmed',
 'Your dental checkup appointment has been confirmed.',
 'sent',
 '2026-11-30 15:05:00',
 '2026-11-30 15:05:00'),

(1, 1, 'reminder',
 'in_app',
 'Appointment Reminder',
 'Reminder: Your appointment is scheduled for December 1, 2026.',
 'pending',
 '2026-12-01 08:00:00',
 NULL),

(5, NULL, 'waiting_list',
 'in_app',
 'Waiting List Registration',
 'You have successfully joined the waiting list.',
 'sent',
 '2026-11-30 15:10:00',
 '2026-11-30 15:10:00');


-- =========================================
-- 6. PAYMENTS
-- =========================================

INSERT INTO payments
(appointment_id, customer_id, amount,
 payment_method, payment_status,
 transaction_reference, payment_date)
VALUES

(1, 1, 500.00,
 'upi', 'successful',
 'TXN-APT-0001',
 '2026-11-30 15:15:00'),

(2, 5, 800.00,
 'card', 'successful',
 'TXN-APT-0002',
 '2026-11-30 15:20:00');


-- =========================================
-- 7. QR VERIFICATIONS
-- =========================================

INSERT INTO qr_verifications
(appointment_id, qr_token, expires_at,
 verification_status, verified_by, verified_at)
VALUES

(1, 'QR-TOKEN-APT-0001',
 '2026-12-01 10:30:00',
 'generated', NULL, NULL),

(2, 'QR-TOKEN-APT-0002',
 '2026-12-01 10:45:00',
 'generated', NULL, NULL);


-- =========================================
-- 8. AUDIT LOGS
-- =========================================

INSERT INTO audit_logs
(user_id, action, entity_type, entity_id,
 old_values, new_values, ip_address, description)
VALUES

(4, 'CREATE', 'SERVICE', '1',
 NULL,
 JSON_OBJECT('service_name', 'General Consultation',
             'price', 500.00),
 '127.0.0.1',
 'Administrator created a general consultation service.'),

(4, 'CREATE', 'SERVICE', '2',
 NULL,
 JSON_OBJECT('service_name', 'Dental Checkup',
             'price', 800.00),
 '127.0.0.1',
 'Administrator created a dental checkup service.'),

(1, 'BOOK', 'APPOINTMENT', '1',
 NULL,
 JSON_OBJECT('booking_reference', 'APT-2026-0001',
             'status', 'confirmed'),
 '127.0.0.1',
 'Customer booked a general consultation.'),

(5, 'BOOK', 'APPOINTMENT', '2',
 NULL,
 JSON_OBJECT('booking_reference', 'APT-2026-0002',
             'status', 'confirmed'),
 '127.0.0.1',
 'Customer booked a dental checkup.'),

(4, 'CREATE', 'WAITING_LIST', '1',
 NULL,
 JSON_OBJECT('customer_id', 5,
             'queue_position', 1),
 '127.0.0.1',
 'Customer was added to the waiting list.');

