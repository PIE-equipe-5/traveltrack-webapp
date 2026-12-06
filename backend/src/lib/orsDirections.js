// Calcul d'itinéraires piétons via OpenRouteService (HeiGIT, Allemagne).
// Seul le serveur contacte ORS : la clé reste secrète et l'identité de
// l'utilisateur n'est jamais transmise au service tiers.

const ORS_WALKING_DIRECTIONS_URL =
  'https://api.openrouteservice.org/v2/directions/foot-walking/geojson';
const ORS_REQUEST_TIMEOUT_IN_MILLISECONDS = 8000;

// Codes d'erreur ORS signifiant qu'aucun chemin piéton n'existe entre les points.
// https://giscience.github.io/openrouteservice/api-reference/error-codes
const ORS_ROUTE_NOT_FOUND_ERROR_CODES = new Set([2009, 2010]);

class DirectionsNotConfiguredError extends Error {}
class RouteNotFoundError extends Error {}
class DirectionsUpstreamError extends Error {}

// Transforme la réponse GeoJSON d'ORS en un itinéraire simple pour l'app.
// ORS donne les coordonnées dans l'ordre [longitude, latitude].
function parseOrsRouteResponse(orsResponseBody) {
  const routeFeature = orsResponseBody?.features?.[0];
  const routeCoordinates = routeFeature?.geometry?.coordinates;
  const routeSummary = routeFeature?.properties?.summary;

  if (!Array.isArray(routeCoordinates) || routeCoordinates.length < 2 || !routeSummary) {
    throw new DirectionsUpstreamError('Réponse ORS inattendue');
  }

  return {
    distanceInMeters: Number(routeSummary.distance) || 0,
    durationInSeconds: Number(routeSummary.duration) || 0,
    points: routeCoordinates.map(([longitude, latitude]) => ({ latitude, longitude })),
  };
}

// Convertit une réponse d'erreur ORS en l'erreur métier correspondante.
function toDirectionsError(httpStatus, orsErrorBody) {
  const orsErrorCode = orsErrorBody?.error?.code;
  if (httpStatus === 404 || ORS_ROUTE_NOT_FOUND_ERROR_CODES.has(orsErrorCode)) {
    return new RouteNotFoundError('Aucun itinéraire piéton trouvé');
  }
  return new DirectionsUpstreamError(`ORS a répondu ${httpStatus}`);
}

async function readJsonSafely(response) {
  try {
    return await response.json();
  } catch {
    return null;
  }
}

async function fetchWalkingRoute({ fromPoint, toPoint }) {
  const orsApiKey = process.env.ORS_API_KEY;
  if (!orsApiKey) throw new DirectionsNotConfiguredError('ORS_API_KEY manquante');

  let orsResponse;
  try {
    orsResponse = await fetch(ORS_WALKING_DIRECTIONS_URL, {
      method: 'POST',
      headers: {
        Authorization: orsApiKey,
        'Content-Type': 'application/json',
        Accept: 'application/geo+json',
      },
      body: JSON.stringify({
        coordinates: [
          [fromPoint.longitude, fromPoint.latitude],
          [toPoint.longitude, toPoint.latitude],
        ],
      }),
      signal: AbortSignal.timeout(ORS_REQUEST_TIMEOUT_IN_MILLISECONDS),
    });
  } catch (networkError) {
    throw new DirectionsUpstreamError(`ORS injoignable : ${networkError.message}`);
  }

  const orsResponseBody = await readJsonSafely(orsResponse);
  if (!orsResponse.ok) throw toDirectionsError(orsResponse.status, orsResponseBody);
  return parseOrsRouteResponse(orsResponseBody);
}

module.exports = {
  fetchWalkingRoute,
  parseOrsRouteResponse,
  toDirectionsError,
  DirectionsNotConfiguredError,
  RouteNotFoundError,
  DirectionsUpstreamError,
};
