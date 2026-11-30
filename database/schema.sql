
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

