-- Seed data reflecting the worked examples in the CAMS requirements doc

INSERT INTO roles (role_name, description) VALUES
('Administrator','Manages users and system configuration'),
('Registrar','Manages student academic records'),
('AcademicOfficer','Manages programmes, courses and class allocation'),
('Lecturer','Manages teaching and student marks'),
('Student','Views personal academic information'),
('FinanceOfficer','Manages fees and payments'),
('Dean','Views reports and approves academic results');

INSERT INTO permissions (permission_name) VALUES
('CREATE_USER'),('DISABLE_USER'),('RESET_PASSWORD'),
('CREATE_STUDENT'),('UPDATE_STUDENT'),('VIEW_STUDENT'),
('MANAGE_PROGRAMME'),('MANAGE_COURSE'),('ASSIGN_LECTURER'),
('ENTER_MARKS'),('SUBMIT_MARKS'),('VIEW_RESULTS'),
('RECORD_PAYMENT'),('VIEW_FINANCE_REPORT'),
('APPROVE_RESULTS'),('VIEW_REPORTS'),('VIEW_AUDIT_LOG');

-- Role -> permission mapping (abridged, extend as needed)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.role_id, p.permission_id FROM roles r, permissions p
WHERE (r.role_name='Administrator')
   OR (r.role_name='Registrar' AND p.permission_name IN ('CREATE_STUDENT','UPDATE_STUDENT','VIEW_STUDENT'))
   OR (r.role_name='AcademicOfficer' AND p.permission_name IN ('MANAGE_PROGRAMME','MANAGE_COURSE','ASSIGN_LECTURER'))
   OR (r.role_name='Lecturer' AND p.permission_name IN ('ENTER_MARKS','SUBMIT_MARKS','VIEW_RESULTS'))
   OR (r.role_name='Student' AND p.permission_name IN ('VIEW_RESULTS'))
   OR (r.role_name='FinanceOfficer' AND p.permission_name IN ('RECORD_PAYMENT','VIEW_FINANCE_REPORT'))
   OR (r.role_name='Dean' AND p.permission_name IN ('APPROVE_RESULTS','VIEW_REPORTS'));

INSERT INTO departments (department_name) VALUES
('Information Technology'),('Education'),('Business Studies');

INSERT INTO programmes (programme_name, department_id, duration_years) VALUES
('Diploma in Information Technology', 1, 2),
('Bachelor of Education', 2, 3),
('Certificate in Business Administration', 3, 1);

INSERT INTO courses (course_code, course_name, credit_hours, department_id) VALUES
('DIT201','Database Systems',3,1),
('DIT202','Computer Networks',3,1),
('DIT203','Operating Systems',3,1);

INSERT INTO academic_years (year_label, start_date, end_date) VALUES
('2025/2026','2025-09-01','2026-08-31');

INSERT INTO semesters (academic_year_id, semester_name, start_date, end_date) VALUES
(1,'Semester 1','2025-09-01','2026-01-31'),
(1,'Semester 2','2026-02-01','2026-06-30');
