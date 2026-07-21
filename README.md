# College Academic Management System (CAMS)

A multi-user academic management system demonstrating role-based access
control (RBAC), relational database design, and audit logging for a
college environment (students, programmes, courses, enrolment, marks,
fees).

## Stack

- **Database:** MySQL 8.0 (InnoDB)
- **API:** Node.js + Express
- **Auth:** JWT, Argon2id password hashing
- **Access control:** Role-based (RBAC) + row-level ownership checks

## Project structure

```
cams/
├── database/
│   ├── schema.sql       # Full DDL: users, RBAC, academic structure, marks, finance, audit
│   └── seed.sql         # Sample roles, permissions, departments, programmes, courses
├── backend/
│   ├── src/
│   │   ├── config/db.js         # MySQL connection pool
│   │   ├── middleware/auth.js   # JWT verification
│   │   ├── middleware/rbac.js   # requireRole / requireSelfOrRole
│   │   ├── controllers/         # auth, users, students, marks
│   │   ├── routes/index.js      # endpoint -> role mapping
│   │   └── utils/               # password hashing, audit logging
│   └── package.json
└── docs/
    └── ERD.md
```

## Implemented so far

| Module | Status | Notes |
|---|---|---|
| Auth (login/logout) | ✅ | JWT with embedded roles + linked student/lecturer id |
| User management | ✅ | Administrator creates users, assigns roles, disables accounts |
| Student registration | ✅ | Registrar creates/lists students |
| Marks entry | ✅ | Lecturer restricted to their **own** course offering (enforced in SQL join, not just trusted from the client) |
| Row-level result access | ✅ | Student can only fetch `/students/:id/results` for their own id |
| Weighted final mark calculation | ✅ | `SUM((obtained/max) * weight_percent)` per the 30/70 formula in the spec |
| Audit logging | ✅ | Every login/create/update writes `old_value`/`new_value` to `audit_logs` |
| Course/programme/offering CRUD | 🔲 Scaffolding ready, follows the same controller/route pattern as `studentController.js` |
| Fees & payments | 🔲 Schema complete; controller not yet written — same pattern as `marksController.js` |
| Reports (Dean/Principal) | 🔲 Read-only aggregate queries over existing tables |

The unfinished items are deliberately left as schema + design rather than
padded-out code, since they are mechanically the same pattern already
demonstrated (controller → parameterised query → `requireRole` → `logAction`).

## Setup

```bash
# 1. Create the database
mysql -u root -p -e "CREATE DATABASE cams CHARACTER SET utf8mb4;"
mysql -u root -p cams < database/schema.sql
mysql -u root -p cams < database/seed.sql

# 2. Configure the API
cd backend
cp .env.example .env    # fill in DB credentials + a random JWT_SECRET
npm install

# 3. Run
npm run dev              # nodemon, for local development
# or
npm start
```

Create the first Administrator account directly in SQL (chicken-and-egg
problem — no one can call `POST /users` until one exists):

```sql
-- password hash generated via: node -e "require('argon2').hash('yourpassword').then(console.log)"
INSERT INTO users (username, email, password_hash) VALUES ('admin', 'admin@college.ac.tz', '<argon2-hash>');
INSERT INTO user_roles (user_id, role_id) SELECT 1, role_id FROM roles WHERE role_name='Administrator';
```

## Design decisions worth flagging to reviewers/examiners

1. **RBAC is enforced server-side**, not just modeled in the database — the
   `requireRole` / `requireSelfOrRole` middleware rejects requests before
   they touch a controller.
2. **Marks entry is scoped by SQL join**, not by trusting a `lecturerId`
   from the request body — a lecturer literally cannot write another
   lecturer's marks, even if they tamper with the request payload.
3. **Audit logs capture before/after state** as JSON, which the original
   spec described narratively but didn't schema for.
4. **Money and marks use `DECIMAL`**, not `FLOAT`, to avoid rounding
   errors in fee balances and weighted averages.
5. **Passwords hashed with Argon2id**, matching current OWASP guidance as
   of this writing.

## License

MIT — intended as an academic/demonstration project.
