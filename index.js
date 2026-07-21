const express = require('express');
const router = express.Router();

const { authenticate } = require('../middleware/auth');
const { requireRole, requireSelfOrRole } = require('../middleware/rbac');

const authController = require('../controllers/authController');
const userController = require('../controllers/userController');
const studentController = require('../controllers/studentController');
const marksController = require('../controllers/marksController');

// --- Auth ---
router.post('/auth/login', authController.login);
router.post('/auth/logout', authenticate, authController.logout);

// --- Users (Administrator only) ---
router.post('/users', authenticate, requireRole(['Administrator']), userController.createUser);
router.patch('/users/:id/disable', authenticate, requireRole(['Administrator']), userController.disableUser);

// --- Students (Registrar creates/lists; Student/staff view own or any results) ---
router.post('/students', authenticate, requireRole(['Registrar']), studentController.registerStudent);
router.get('/students', authenticate, requireRole(['Registrar', 'AcademicOfficer', 'Dean', 'Administrator']), studentController.listStudents);
router.get(
  '/students/:id/results',
  authenticate,
  requireSelfOrRole(['Registrar', 'Lecturer', 'Dean', 'AcademicOfficer'], (req) => Number(req.params.id)),
  studentController.getStudentResults
);

// --- Marks (Lecturer only, scoped to their own course offering) ---
router.post('/marks', authenticate, requireRole(['Lecturer']), marksController.enterMark);
router.get(
  '/offerings/:offeringId/students/:studentId/final-mark',
  authenticate,
  requireRole(['Lecturer', 'Registrar', 'Dean', 'AcademicOfficer']),
  marksController.getWeightedFinalMark
);

module.exports = router;
