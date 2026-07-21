/**
 * requireRole(['Administrator','Registrar']) - blocks access unless the
 * authenticated user holds at least one of the listed roles.
 * This enforces the "principle of least privilege" called out in the
 * requirements review (e.g. Administrator must not directly edit marks).
 */
function requireRole(allowedRoles) {
  return (req, res, next) => {
    const userRoles = req.user?.roles || [];
    const hasAccess = userRoles.some(r => allowedRoles.includes(r));
    if (!hasAccess) {
      return res.status(403).json({ error: 'Forbidden: insufficient role' });
    }
    next();
  };
}

/**
 * requireSelfOrRole - used for endpoints like GET /students/:id/results
 * where a Student may view only their OWN record, but staff roles may
 * view any record. This implements the data-level access control
 * described in the requirements (Asha cannot view John's results).
 */
function requireSelfOrRole(allowedStaffRoles, ownerParamResolver) {
  return (req, res, next) => {
    const userRoles = req.user?.roles || [];
    if (userRoles.some(r => allowedStaffRoles.includes(r))) return next();

    const ownerId = ownerParamResolver(req);
    if (userRoles.includes('Student') && req.user.studentId === ownerId) {
      return next();
    }
    return res.status(403).json({ error: 'Forbidden: you may only access your own records' });
  };
}

module.exports = { requireRole, requireSelfOrRole };
