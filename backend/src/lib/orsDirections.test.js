const test = require('node:test');
const assert = require('node:assert/strict');

const {
  fetchWalkingRoute,
  parseOrsRouteResponse,
  toDirectionsError,
  DirectionsNotConfiguredError,
  RouteNotFoundError,
  DirectionsUpstreamError,
} = require('./orsDirections');

const orsRouteResponseFixture = {
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: { summary: { distance: 3712.4, duration: 2672.9 } },
      geometry: {
        type: 'LineString',
        coordinates: [
          [2.2945, 48.8584],
          [2.3101, 48.8612],
          [2.3376, 48.8606],
        ],
      },
    },
  ],
};

test("la réponse ORS devient un itinéraire en { latitude, longitude }", () => {
  const walkingRoute = parseOrsRouteResponse(orsRouteResponseFixture);
  assert.equal(walkingRoute.distanceInMeters, 3712.4);
  assert.equal(walkingRoute.durationInSeconds, 2672.9);
  assert.deepEqual(walkingRoute.points[0], { latitude: 48.8584, longitude: 2.2945 });
  assert.equal(walkingRoute.points.length, 3);
});

test('une réponse ORS sans tracé est rejetée', () => {
  assert.throws(() => parseOrsRouteResponse({ features: [] }), DirectionsUpstreamError);
  assert.throws(() => parseOrsRouteResponse(null), DirectionsUpstreamError);
});

test('les codes ORS « point non routable » donnent RouteNotFoundError', () => {
  assert.ok(toDirectionsError(400, { error: { code: 2010 } }) instanceof RouteNotFoundError);
  assert.ok(toDirectionsError(404, null) instanceof RouteNotFoundError);
});

test('les autres erreurs ORS donnent DirectionsUpstreamError', () => {
  assert.ok(toDirectionsError(429, null) instanceof DirectionsUpstreamError);
  assert.ok(toDirectionsError(500, { error: { code: 2099 } }) instanceof DirectionsUpstreamError);
});

test('sans clé ORS, le calcul est refusé avant tout appel réseau', async () => {
  const previousOrsApiKey = process.env.ORS_API_KEY;
  delete process.env.ORS_API_KEY;
  try {
    await assert.rejects(
      fetchWalkingRoute({
        fromPoint: { latitude: 48.8584, longitude: 2.2945 },
        toPoint: { latitude: 48.8606, longitude: 2.3376 },
      }),
      DirectionsNotConfiguredError,
    );
  } finally {
    if (previousOrsApiKey !== undefined) process.env.ORS_API_KEY = previousOrsApiKey;
  }
});
