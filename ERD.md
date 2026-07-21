# Entity Relationship Overview

## Identity & Access
```
users (1) ──< user_roles >── (1) roles (1) ──< role_permissions >── (1) permissions
users (1) ──< password_reset_tokens
users (1) ──< audit_logs
```

## Academic structure
```
departments (1) ──< programmes ──< students
departments (1) ──< courses ──< course_offerings
academic_years (1) ──< semesters
academic_years (1) ──< course_offerings
semesters (1) ──< course_offerings
lecturers (1) ──< course_offerings
```

## Enrolment & assessment
```
students (1) ──< enrolments >── (1) course_offerings
course_offerings (1) ──< assessments (1) ──< marks >── (1) students
```

## Finance
```
students (1) ──< invoices (1) ──< payments
```

## Cardinality notes
- `users.user_id` is 1:1 (optional) with `students.user_id` and
  `lecturers.user_id` — a person's login account is separate from their
  academic/business profile, per the distinction the original spec draws
  in §16.
- `enrolments` and `user_roles` are the two genuine many-to-many
  relationships in the system.
- `marks.entered_by` and `payments.recorded_by` both reference
  `users.user_id` directly (not `lecturers`/`finance officers`) so any
  staff action is traceable to a login account regardless of role.
