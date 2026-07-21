-- =====================================================================
-- College Academic Management System (CAMS) - Database Schema
-- Engine: MySQL 8.0+ (InnoDB, utf8mb4)
-- =====================================================================
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 1. IDENTITY & ACCESS (RBAC)
-- ---------------------------------------------------------------------
CREATE TABLE users (
    user_id             INT AUTO_INCREMENT PRIMARY KEY,
    username            VARCHAR(50)  NOT NULL UNIQUE,
    email               VARCHAR(120) NOT NULL UNIQUE,
    password_hash       VARCHAR(255) NOT NULL,
    password_algo       VARCHAR(20)  NOT NULL DEFAULT 'argon2id',
    status               ENUM('active','disabled','locked') NOT NULL DEFAULT 'active',
    failed_login_attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
    last_login_at       DATETIME NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE password_reset_tokens (
    token_id     INT AUTO_INCREMENT PRIMARY KEY,
    user_id      INT NOT NULL,
    token_hash   VARCHAR(255) NOT NULL,
    expires_at   DATETIME NOT NULL,
    used_at      DATETIME NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE roles (
    role_id     INT AUTO_INCREMENT PRIMARY KEY,
    role_name   VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE permissions (
    permission_id   INT AUTO_INCREMENT PRIMARY KEY,
    permission_name VARCHAR(80) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE user_roles (
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    PRIMARY KEY (user_id, role_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE role_permissions (
    role_id       INT NOT NULL,
    permission_id INT NOT NULL,
    PRIMARY KEY (role_id, permission_id),
    FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE CASCADE,
    FOREIGN KEY (permission_id) REFERENCES permissions(permission_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. ACADEMIC STRUCTURE
-- ---------------------------------------------------------------------
CREATE TABLE departments (
    department_id   INT AUTO_INCREMENT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE programmes (
    programme_id   INT AUTO_INCREMENT PRIMARY KEY,
    programme_name VARCHAR(150) NOT NULL,
    department_id  INT NOT NULL,
    duration_years TINYINT UNSIGNED NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE academic_years (
    academic_year_id INT AUTO_INCREMENT PRIMARY KEY,
    year_label        VARCHAR(20) NOT NULL UNIQUE,   -- e.g. '2025/2026'
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL
) ENGINE=InnoDB;

CREATE TABLE semesters (
    semester_id       INT AUTO_INCREMENT PRIMARY KEY,
    academic_year_id  INT NOT NULL,
    semester_name     VARCHAR(30) NOT NULL,           -- e.g. 'Semester 1'
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL,
    FOREIGN KEY (academic_year_id) REFERENCES academic_years(academic_year_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE courses (
    course_id     INT AUTO_INCREMENT PRIMARY KEY,
    course_code   VARCHAR(20) NOT NULL UNIQUE,
    course_name   VARCHAR(150) NOT NULL,
    credit_hours  TINYINT UNSIGNED NOT NULL,
    department_id INT NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. PEOPLE
-- ---------------------------------------------------------------------
CREATE TABLE students (
    student_id          INT AUTO_INCREMENT PRIMARY KEY,
    registration_number VARCHAR(30) NOT NULL UNIQUE,
    user_id             INT UNIQUE,                 -- login account (nullable until created)
    first_name          VARCHAR(60) NOT NULL,
    last_name            VARCHAR(60) NOT NULL,
    gender              ENUM('male','female','other') NOT NULL,
    date_of_birth       DATE NOT NULL,
    programme_id        INT NOT NULL,
    admission_year       YEAR NOT NULL,
    status               ENUM('active','suspended','graduated','deferred','withdrawn') NOT NULL DEFAULT 'active',
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    FOREIGN KEY (programme_id) REFERENCES programmes(programme_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE lecturers (
    lecturer_id   INT AUTO_INCREMENT PRIMARY KEY,
    staff_number  VARCHAR(30) NOT NULL UNIQUE,
    user_id       INT UNIQUE,
    first_name    VARCHAR(60) NOT NULL,
    last_name     VARCHAR(60) NOT NULL,
    department_id INT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. TEACHING & ENROLMENT
-- ---------------------------------------------------------------------
CREATE TABLE course_offerings (
    offering_id       INT AUTO_INCREMENT PRIMARY KEY,
    course_id         INT NOT NULL,
    academic_year_id  INT NOT NULL,
    semester_id       INT NOT NULL,
    lecturer_id       INT NOT NULL,
    class_name        VARCHAR(50) NOT NULL,
    UNIQUE KEY uq_offering (course_id, academic_year_id, semester_id, class_name),
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE RESTRICT,
    FOREIGN KEY (academic_year_id) REFERENCES academic_years(academic_year_id) ON DELETE RESTRICT,
    FOREIGN KEY (semester_id) REFERENCES semesters(semester_id) ON DELETE RESTRICT,
    FOREIGN KEY (lecturer_id) REFERENCES lecturers(lecturer_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE enrolments (
    enrolment_id   INT AUTO_INCREMENT PRIMARY KEY,
    student_id     INT NOT NULL,
    offering_id    INT NOT NULL,
    enrolment_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    status          ENUM('enrolled','dropped','completed') NOT NULL DEFAULT 'enrolled',
    UNIQUE KEY uq_enrolment (student_id, offering_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (offering_id) REFERENCES course_offerings(offering_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. ASSESSMENT & MARKS
-- ---------------------------------------------------------------------
CREATE TABLE assessments (
    assessment_id    INT AUTO_INCREMENT PRIMARY KEY,
    offering_id      INT NOT NULL,
    assessment_name  VARCHAR(100) NOT NULL,
    assessment_type  ENUM('assignment','test','final_exam','project','other') NOT NULL,
    maximum_marks    DECIMAL(5,2) NOT NULL,
    weight_percent   DECIMAL(5,2) NOT NULL,   -- e.g. 30.00, must sum to 100 per offering (enforced in app layer)
    FOREIGN KEY (offering_id) REFERENCES course_offerings(offering_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE marks (
    mark_id         INT AUTO_INCREMENT PRIMARY KEY,
    assessment_id   INT NOT NULL,
    student_id      INT NOT NULL,
    marks_obtained  DECIMAL(5,2) NOT NULL,
    entered_by      INT NOT NULL,             -- user_id of lecturer
    entered_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_final        BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE KEY uq_mark (assessment_id, student_id),
    FOREIGN KEY (assessment_id) REFERENCES assessments(assessment_id) ON DELETE CASCADE,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (entered_by) REFERENCES users(user_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. FINANCE
-- ---------------------------------------------------------------------
CREATE TABLE invoices (
    invoice_id       INT AUTO_INCREMENT PRIMARY KEY,
    student_id       INT NOT NULL,
    academic_year_id INT NOT NULL,
    amount           DECIMAL(12,2) NOT NULL,
    due_date         DATE NOT NULL,
    status            ENUM('unpaid','partial','paid','overdue') NOT NULL DEFAULT 'unpaid',
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (academic_year_id) REFERENCES academic_years(academic_year_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE payments (
    payment_id      INT AUTO_INCREMENT PRIMARY KEY,
    invoice_id      INT NOT NULL,
    amount_paid     DECIMAL(12,2) NOT NULL,
    payment_date    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_method  ENUM('cash','bank_transfer','mobile_money','cheque') NOT NULL,
    receipt_number  VARCHAR(40) NOT NULL UNIQUE,
    recorded_by     INT NOT NULL,
    FOREIGN KEY (invoice_id) REFERENCES invoices(invoice_id) ON DELETE CASCADE,
    FOREIGN KEY (recorded_by) REFERENCES users(user_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. AUDIT TRAIL
-- ---------------------------------------------------------------------
CREATE TABLE audit_logs (
    log_id       BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id      INT NULL,
    action        ENUM('CREATE','UPDATE','DELETE','LOGIN','LOGOUT') NOT NULL,
    table_name   VARCHAR(60) NOT NULL,
    record_id    INT NULL,
    old_value    JSON NULL,
    new_value    JSON NULL,
    ip_address   VARCHAR(45) NULL,
    action_time  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Indexes for common lookups
-- ---------------------------------------------------------------------
CREATE INDEX idx_students_programme ON students(programme_id);
CREATE INDEX idx_offerings_lecturer ON course_offerings(lecturer_id);
CREATE INDEX idx_enrolments_student ON enrolments(student_id);
CREATE INDEX idx_marks_student ON marks(student_id);
CREATE INDEX idx_invoices_student ON invoices(student_id);
CREATE INDEX idx_audit_user ON audit_logs(user_id);

SET FOREIGN_KEY_CHECKS = 1;
