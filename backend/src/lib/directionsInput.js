const { distanceInMeters, isValidLatitude, isValidLongitude } = require('./distance');

// Au-delà, un itinéraire à pied n'a pas de sens pour l'app et consommerait
// inutilement le quota OpenRouteService.
const MAXIMUM_STRAIGHT_LINE_DISTANCE_IN_METERS = 30000;

function parseCoordinate(rawValue) {
  if (typeof rawValue !== 'string' || rawValue.trim() === '') return Number.NaN;
  return Number(rawValue);
}

function parsePoint(rawLatitude, rawLongitude) {
  const latitude = parseCoordinate(rawLatitude);
  const longitude = parseCoordinate(rawLongitude);
  if (!isValidLatitude(latitude) || !isValidLongitude(longitude)) return null;
  return { latitude, longitude };
}

// Lit les paramètres de GET /api/directions :
// { fromPoint, toPoint } ou { errorMessage }.
function parseDirectionsQuery(query) {
  const fromPoint = parsePoint(query?.fromLat, query?.fromLng);
  if (!fromPoint) return { errorMessage: 'Le point de départ (fromLat, fromLng) est invalide' };

  const toPoint = parsePoint(query?.toLat, query?.toLng);
  if (!toPoint) return { errorMessage: 'La destination (toLat, toLng) est invalide' };

  if (distanceInMeters(fromPoint, toPoint) > MAXIMUM_STRAIGHT_LINE_DISTANCE_IN_METERS) {
    return { errorMessage: 'La destination est trop éloignée pour un itinéraire à pied' };
  }

  return { fromPoint, toPoint };
}

module.exports = { parseDirectionsQuery, MAXIMUM_STRAIGHT_LINE_DISTANCE_IN_METERS };
