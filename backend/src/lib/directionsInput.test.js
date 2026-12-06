const test = require('node:test');
const assert = require('node:assert/strict');

const { parseDirectionsQuery } = require('./directionsInput');

const eiffelToLouvreQuery = {
  fromLat: '48.8584',
  fromLng: '2.2945',
  toLat: '48.8606',
  toLng: '2.3376',
};

test('des coordonnées valides donnent les deux points', () => {
  assert.deepEqual(parseDirectionsQuery(eiffelToLouvreQuery), {
    fromPoint: { latitude: 48.8584, longitude: 2.2945 },
    toPoint: { latitude: 48.8606, longitude: 2.3376 },
  });
});

test('un point de départ manquant est refusé', () => {
  const { fromLat, ...queryWithoutFromLatitude } = eiffelToLouvreQuery;
  assert.ok(parseDirectionsQuery(queryWithoutFromLatitude).errorMessage);
});

test('une valeur vide ou non numérique est refusée', () => {
  assert.ok(parseDirectionsQuery({ ...eiffelToLouvreQuery, toLng: '' }).errorMessage);
  assert.ok(parseDirectionsQuery({ ...eiffelToLouvreQuery, toLat: 'abc' }).errorMessage);
});

test('une latitude hors limites est refusée', () => {
  assert.ok(parseDirectionsQuery({ ...eiffelToLouvreQuery, toLat: '91' }).errorMessage);
});

test('une destination trop éloignée est refusée', () => {
  const parisToLyonQuery = { ...eiffelToLouvreQuery, toLat: '45.7640', toLng: '4.8357' };
  assert.ok(parseDirectionsQuery(parisToLyonQuery).errorMessage);
});

test('une requête absente est refusée sans planter', () => {
  assert.ok(parseDirectionsQuery(undefined).errorMessage);
});
