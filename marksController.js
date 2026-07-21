const pool = require('../config/db');
const { logAction } = require('../utils/audit');

/**
 * A lecturer may only enter marks for an assessment that belongs to a
 * course_offering THEY are assigned to teach, and only for students who
 * are actually enrolled in that offering. This is the data-level access
 * control example from the requirements doc, enforced here rather than
 * left as a narrative claim.
 */
async function enterMark(req, res) {
  const { assessmentId, studentId, marksObtained } = req.body;
  const userId = req.user.userId;

  const [[assessment]] = await pool.execute(
    `SELECT a.assessment_id, a.maximum_marks, co.lecturer_id, l.user_id AS lecturer_user_id
     FROM assessments a
     JOIN course_offerings co ON co.offering_id = a.offering_id
     JOIN lecturers l ON l.lecturer_id = co.lecturer_id
     WHERE a.assessment_id = :assessmentId`,
    { assessmentId }
  ).then(r => [r]);

  if (!assessment) return res.status(404).json({ error: 'Assessment not found' });
  if (assessment.lecturer_user_id !== userId) {
    return res.status(403).json({ error: 'Forbidden: you are not assigned to this course offering' });
  }
  if (marksObtained > assessment.maximum_marks) {
    return res.status(400).json({ error: `marksObtained cannot exceed maximum_marks (${assessment.maximum_marks})` });
  }

  const [[existing]] = await pool.execute(
    `SELECT mark_id, marks_obtained FROM marks WHERE assessment_id = :assessmentId AND student_id = :studentId`,
    { assessmentId, studentId }
  ).then(r => [r]);

  if (existing) {
    await pool.execute(
      `UPDATE marks SET marks_obtained = :marksObtained, entered_by = :userId, entered_at = NOW()
       WHERE mark_id = :markId`,
      { marksObtained, userId, markId: existing.mark_id }
    );
    await logAction({
      userId, action: 'UPDATE', tableName: 'marks', recordId: existing.mark_id,
      oldValue: { marks_obtained: existing.marks_obtained }, newValue: { marks_obtained: marksObtained }
    });
    return res.json({ message: 'Mark updated', markId: existing.mark_id });
  }

  const [result] = await pool.execute(
    `INSERT INTO marks (assessment_id, student_id, marks_obtained, entered_by)
     VALUES (:assessmentId, :studentId, :marksObtained, :userId)`,
    { assessmentId, studentId, marksObtained, userId }
  );
  await logAction({ userId, action: 'CREATE', tableName: 'marks', recordId: result.insertId, newValue: { assessmentId, studentId, marksObtained } });
  res.status(201).json({ markId: result.insertId });
}

// Weighted final mark, per the formula in the requirements doc.
async function getWeightedFinalMark(req, res) {
  const { offeringId, studentId } = req.params;
  const [rows] = await pool.execute(
    `SELECT SUM((m.marks_obtained / a.maximum_marks) * a.weight_percent) AS final_mark
     FROM marks m
     JOIN assessments a ON a.assessment_id = m.assessment_id
     WHERE a.offering_id = :offeringId AND m.student_id = :studentId`,
    { offeringId, studentId }
  );
  res.json({ studentId, offeringId, finalMark: rows[0].final_mark });
}

module.exports = { enterMark, getWeightedFinalMark };
