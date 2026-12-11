// Must run after requireAuth. Admins and editors can create quests.
const { USER_ROLES, requireRole } = require('./requireRole');

module.exports = requireRole(
  [USER_ROLES.admin, USER_ROLES.editor],
  'Création de quêtes réservée aux administrateurs et aux éditeurs',
);
