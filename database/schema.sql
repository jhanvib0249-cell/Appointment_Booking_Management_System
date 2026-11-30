
-- Create Appointment Booking Management Database

CREATE DATABASE IF NOT EXISTS abms;

-- Select the database
USE abms;

-- Display available databases
SHOW DATABASES;


CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,

    full_name VARCHAR(100) NOT NULL,

    email VARCHAR(150) NOT NULL UNIQUE,

    phone VARCHAR(15) UNIQUE,

    password_hash VARCHAR(255) NOT NULL,

    role ENUM('customer', 'provider', 'admin')
        NOT NULL DEFAULT 'customer',

    is_active BOOLEAN DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;


CREATE TABLE services (
    service_id INT AUTO_INCREMENT PRIMARY KEY,

    service_name VARCHAR(120) NOT NULL UNIQUE,

    description TEXT,

    duration_minutes INT NOT NULL,

    price DECIMAL(10,2) NOT NULL DEFAULT 0.00,

    is_active BOOLEAN DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT chk_service_duration
        CHECK (duration_minutes > 0),

    CONSTRAINT chk_service_price
        CHECK (price >= 0)
) ENGINE=InnoDB;


CREATE TABLE providers (
    provider_id INT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NOT NULL UNIQUE,

    specialization VARCHAR(120),

    qualification VARCHAR(150),

    experience_years INT DEFAULT 0,

    bio TEXT,

    verification_status ENUM(
        'pending',
        'verified',
        'rejected'
    ) DEFAULT 'pending',

    is_available BOOLEAN DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_provider_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    CONSTRAINT chk_provider_experience
        CHECK (experience_years >= 0)
) ENGINE=InnoDB;

CREATE TABLE provider_services (
    provider_id INT NOT NULL,
    service_id INT NOT NULL,

    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    is_active BOOLEAN DEFAULT TRUE,

    PRIMARY KEY (provider_id, service_id),

    CONSTRAINT fk_ps_provider
        FOREIGN KEY (provider_id)
        REFERENCES providers(provider_id),

    CONSTRAINT fk_ps_service
        FOREIGN KEY (service_id)
        REFERENCES services(service_id)

) ENGINE=InnoDB;


CREATE TABLE availability_rules (
    rule_id INT AUTO_INCREMENT PRIMARY KEY,

    provider_id INT NOT NULL,

    rule_type ENUM(
        'weekly',
        'special',
        'holiday'
    ) NOT NULL DEFAULT 'weekly',

    day_of_week TINYINT NULL,

    specific_date DATE NULL,

    start_time TIME NULL,

    end_time TIME NULL,

    break_start TIME NULL,

    break_end TIME NULL,

    is_active BOOLEAN DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_availability_provider
        FOREIGN KEY (provider_id)
        REFERENCES providers(provider_id),

    CONSTRAINT chk_availability_day
        CHECK (
            day_of_week IS NULL
            OR day_of_week BETWEEN 0 AND 6
        ),

    CONSTRAINT chk_availability_date
        CHECK (
            (rule_type = 'weekly'
                AND day_of_week IS NOT NULL
                AND specific_date IS NULL)
            OR
            (rule_type IN ('special', 'holiday')
                AND specific_date IS NOT NULL)
        ),

    CONSTRAINT chk_availability_time
        CHECK (
            (rule_type = 'holiday'
                AND start_time IS NULL
                AND end_time IS NULL)
            OR
            (rule_type IN ('weekly', 'special')
                AND start_time IS NOT NULL
                AND end_time IS NOT NULL
                AND start_time < end_time)
        ),

    CONSTRAINT chk_availability_break
        CHECK (
            (break_start IS NULL AND break_end IS NULL)
            OR
            (
                break_start IS NOT NULL
                AND break_end IS NOT NULL
                AND break_start < break_end
                AND break_start >= start_time
                AND break_end <= end_time
            )
        ),

    INDEX idx_provider_day (provider_id, day_of_week),

    INDEX idx_provider_date (provider_id, specific_date)

) ENGINE=InnoDB;


CREATE TABLE time_slots (
    slot_id INT AUTO_INCREMENT PRIMARY KEY,

    provider_id INT NOT NULL,

    service_id INT NOT NULL,

    start_datetime DATETIME NOT NULL,

    end_datetime DATETIME NOT NULL,

    status ENUM(
        'available',
        'booked',
        'blocked'
    ) NOT NULL DEFAULT 'available',

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_slot_provider
        FOREIGN KEY (provider_id)
        REFERENCES providers(provider_id),

    CONSTRAINT fk_slot_service
        FOREIGN KEY (service_id)
        REFERENCES services(service_id),

    CONSTRAINT uq_provider_service_slot
        UNIQUE (
            provider_id,
            service_id,
            start_datetime,
            end_datetime
        ),

    CONSTRAINT chk_slot_time
        CHECK (end_datetime > start_datetime),

    INDEX idx_slot_availability (
        provider_id,
        service_id,
        start_datetime,
        status
    )

) ENGINE=InnoDB;

CREATE TABLE appointments (
    appointment_id BIGINT AUTO_INCREMENT PRIMARY KEY,

    booking_reference VARCHAR(30) NOT NULL UNIQUE,

    customer_id INT NOT NULL,
    provider_id INT NOT NULL,
    service_id INT NOT NULL,
    slot_id INT NOT NULL,

    status ENUM(
        'pending',
        'confirmed',
        'completed',
        'cancelled',
        'rejected',
        'no_show',
        'rescheduled'
    ) NOT NULL DEFAULT 'confirmed',

    booking_source ENUM('web', 'admin') DEFAULT 'web',

    customer_notes TEXT,
    cancellation_reason VARCHAR(255),

    booked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    cancelled_at DATETIME NULL,

    active_slot_id INT GENERATED ALWAYS AS (
        CASE
            WHEN status IN ('pending', 'confirmed')
            THEN slot_id
            ELSE NULL
        END
    ) STORED,

    CONSTRAINT fk_appointment_customer
        FOREIGN KEY (customer_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_appointment_provider
        FOREIGN KEY (provider_id)
        REFERENCES providers(provider_id),

    CONSTRAINT fk_appointment_service
        FOREIGN KEY (service_id)
        REFERENCES services(service_id),

    CONSTRAINT fk_appointment_slot
        FOREIGN KEY (slot_id)
        REFERENCES time_slots(slot_id),

    CONSTRAINT uq_active_appointment_slot
        UNIQUE (active_slot_id),

    INDEX idx_appointment_customer_date (customer_id, booked_at),

    INDEX idx_appointment_provider_status (provider_id, status),

    INDEX idx_appointment_service (service_id)

) ENGINE=InnoDB;

CREATE TABLE waiting_list (
    waiting_id BIGINT AUTO_INCREMENT PRIMARY KEY,

    customer_id INT NOT NULL,
    provider_id INT NOT NULL,
    service_id INT NOT NULL,

    preferred_date DATE NOT NULL,
    preferred_time_start TIME NULL,
    preferred_time_end TIME NULL,

    queue_position INT NOT NULL,

    status ENUM(
        'waiting',
        'offered',
        'accepted',
        'expired',
        'cancelled',
        'booked'
    ) NOT NULL DEFAULT 'waiting',

    offered_slot_id INT NULL,
    offer_expires_at DATETIME NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_waiting_customer
        FOREIGN KEY (customer_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_waiting_provider
        FOREIGN KEY (provider_id)
        REFERENCES providers(provider_id),

    CONSTRAINT fk_waiting_service
        FOREIGN KEY (service_id)
        REFERENCES services(service_id),

    CONSTRAINT fk_waiting_slot
        FOREIGN KEY (offered_slot_id)
        REFERENCES time_slots(slot_id),

    CONSTRAINT chk_waiting_queue
        CHECK (queue_position > 0),

    CONSTRAINT chk_waiting_preferred_time
        CHECK (
            preferred_time_start IS NULL
            OR preferred_time_end IS NULL
            OR preferred_time_start < preferred_time_end
        ),

    INDEX idx_waiting_queue (
        provider_id,
        service_id,
        preferred_date,
        status,
        queue_position
    ),

    INDEX idx_waiting_customer (customer_id, status)

) ENGINE=InnoDB;

CREATE TABLE notifications (
    notification_id BIGINT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NOT NULL,
    appointment_id BIGINT NULL,

    notification_type ENUM(
        'booking_confirmation',
        'booking_update',
        'reminder',
        'cancellation',
        'waiting_list',
        'payment'
    ) NOT NULL,

    channel ENUM('in_app', 'email', 'sms') NOT NULL DEFAULT 'in_app',

    title VARCHAR(150) NOT NULL,
    message TEXT NOT NULL,

    status ENUM('pending', 'sent', 'failed', 'read')
        NOT NULL DEFAULT 'pending',

    scheduled_at DATETIME NULL,
    sent_at DATETIME NULL,
    read_at DATETIME NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notification_user
        FOREIGN KEY (user_id) REFERENCES users(user_id),

    CONSTRAINT fk_notification_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(appointment_id),

    INDEX idx_notification_user (user_id, status),
    INDEX idx_notification_schedule (status, scheduled_at)

) ENGINE=InnoDB;

CREATE TABLE qr_verifications (
    verification_id BIGINT AUTO_INCREMENT PRIMARY KEY,

    appointment_id BIGINT NOT NULL,

    qr_token VARCHAR(255) NOT NULL UNIQUE,

    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    expires_at DATETIME NULL,

    verification_status ENUM(
        'generated',
        'verified',
        'expired',
        'revoked'
    ) NOT NULL DEFAULT 'generated',

    verified_by INT NULL,

    verified_at DATETIME NULL,

    CONSTRAINT fk_qr_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(appointment_id),

    CONSTRAINT fk_qr_verifier
        FOREIGN KEY (verified_by)
        REFERENCES users(user_id),

    INDEX idx_qr_appointment (appointment_id),
    INDEX idx_qr_status (verification_status)

) ENGINE=InnoDB;

CREATE TABLE audit_logs (
    log_id BIGINT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NULL,

    action VARCHAR(100) NOT NULL,

    entity_type VARCHAR(100) NOT NULL,

    entity_id VARCHAR(100) NULL,

    old_values JSON NULL,

    new_values JSON NULL,

    ip_address VARCHAR(45) NULL,

    description TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_audit_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE SET NULL,

    INDEX idx_audit_user (user_id),
    INDEX idx_audit_action (action),
    INDEX idx_audit_entity (entity_type, entity_id),
    INDEX idx_audit_created (created_at)

) ENGINE=InnoDB;

