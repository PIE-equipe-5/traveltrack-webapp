const { Router } = require('express');

const { parseDirectionsQuery } = require('../lib/directionsInput');
const {
  fetchWalkingRoute,
  DirectionsNotConfiguredError,
  RouteNotFoundError,
} = require('../lib/orsDirections');

const router = Router();

// GET /api/directions?fromLat=&fromLng=&toLat=&toLng=
// Itinéraire piéton entre la position de l'utilisateur et une quête.
router.get('/', async (req, res) => {
  const { fromPoint, toPoint, errorMessage } = parseDirectionsQuery(req.query);
  if (errorMessage) return res.status(400).json({ error: errorMessage });

  try {
    const walkingRoute = await fetchWalkingRoute({ fromPoint, toPoint });
    return res.json(walkingRoute);
  } catch (directionsError) {
    if (directionsError instanceof RouteNotFoundError) {
      return res.status(404).json({ error: 'Aucun itinéraire piéton trouvé' });
    }
    if (directionsError instanceof DirectionsNotConfiguredError) {
      console.error('Itinéraires indisponibles : ORS_API_KEY non configurée');
      return res.status(503).json({ error: 'Service d\'itinéraire non configuré' });
    }
    console.error('Échec du calcul d\'itinéraire', directionsError);
    return res.status(502).json({ error: 'Service d\'itinéraire indisponible' });
  }
});

module.exports = router;
