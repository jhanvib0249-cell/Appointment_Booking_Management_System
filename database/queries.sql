USE abms;

-- =========================================================
-- APPOINTMENT AND BOOKING MANAGEMENT SYSTEM
-- STEP 11: ADVANCED SQL QUERIES, REPORTS AND VIEWS
-- =========================================================


-- 1. COMPLETE APPOINTMENT DETAILS
-- Combines customer, provider, service and time-slot information.

SELECT
    a.appointment_id,
    a.booking_reference,
    customer.full_name AS customer_name,
    customer.phone AS customer_phone,
    provider_user.full_name AS provider_name,
    s.service_name,
    s.price,
    ts.start_datetime,
    ts.end_datetime,
    a.status AS appointment_status
FROM appointments a
JOIN users customer
    ON a.customer_id = customer.user_id
JOIN providers p
    ON a.provider_id = p.provider_id
JOIN users provider_user
    ON p.user_id = provider_user.user_id
JOIN services s
    ON a.service_id = s.service_id
JOIN time_slots ts
    ON a.slot_id = ts.slot_id
ORDER BY ts.start_datetime;


-- 2. AVAILABLE TIME SLOTS

SELECT
    ts.slot_id,
    u.full_name AS provider_name,
    s.service_name,
    ts.start_datetime,
    ts.end_datetime,
    ts.status
FROM time_slots ts
JOIN providers p
    ON ts.provider_id = p.provider_id
JOIN users u
    ON p.user_id = u.user_id
JOIN services s
    ON ts.service_id = s.service_id
WHERE ts.status = 'available'
ORDER BY ts.start_datetime;


-- 3. CUSTOMER APPOINTMENT HISTORY
-- Change customer_id = 1 to another customer ID when required.

SELECT
    a.booking_reference,
    s.service_name,
    u.full_name AS provider_name,
    ts.start_datetime,
    a.status
FROM appointments a
JOIN services s
    ON a.service_id = s.service_id
JOIN providers p
    ON a.provider_id = p.provider_id
JOIN users u
    ON p.user_id = u.user_id
JOIN time_slots ts
    ON a.slot_id = ts.slot_id
WHERE a.customer_id = 1
ORDER BY ts.start_datetime DESC;


-- 4. PROVIDER SCHEDULE
-- Change provider_id = 1 to another provider ID when required.

SELECT
    u.full_name AS provider_name,
    s.service_name,
    ts.start_datetime,
    ts.end_datetime,
    ts.status
FROM time_slots ts
JOIN providers p
    ON ts.provider_id = p.provider_id
JOIN users u
    ON p.user_id = u.user_id
JOIN services s
    ON ts.service_id = s.service_id
WHERE ts.provider_id = 1
ORDER BY ts.start_datetime;