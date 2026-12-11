// Must run after requireAuth (needs req.user to already be set).
//
// The role is read from the Supabase user's App Metadata (`role`). It is kept in
// sync with the public.user_roles table (see supabase/004_user_roles.sql), so
// it can be changed from the Supabase Table Editor.
// App Metadata (not User Metadata) is used on purpose — it can only be set
// with the service-role key, so a regular user can never grant themselves a
// higher role from the client.
const USER_ROLES = Object.freeze({
  user: 'user',
  editor: 'editor',
  admin: 'admin',
});

function requireRole(allowedRoles, forbiddenMessage) {
  return function checkUserRole(req, res, next) {
    const userRole = req.user?.app_metadata?.role;

    if (!allowedRoles.includes(userRole)) {
      return res.status(403).json({ error: forbiddenMessage });
    }

    next();
  };
}

module.exports = { USER_ROLES, requireRole };
