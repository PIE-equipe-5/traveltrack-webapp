const express = require('express');
const cors = require('cors');

const tripsRouter = require('./routes/trips');
const questsRouter = require('./routes/quests');
const directionsRouter = require('./routes/directions');
const requireAuth = require('./middleware/requireAuth');

const app = express();

app.use(cors({ origin: process.env.ALLOWED_ORIGIN || '*' }));
app.use(express.json());

app.get('/health', (_req, res) => res.json({ status: 'ok' }));

app.use('/api/trips', requireAuth, tripsRouter);
app.use('/api/quests', requireAuth, questsRouter);
app.use('/api/directions', requireAuth, directionsRouter);

module.exports = app;
