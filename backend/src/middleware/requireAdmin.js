// Must run after requireAuth. See requireRole.js for how roles are stored.
const { USER_ROLES, requireRole } = require('./requireRole');

module.exports = requireRole([USER_ROLES.admin], 'Accès réservé aux administrateurs');
