import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { adminRoutes } from './routes/admin';
import { publicRoutes } from './routes/public';
import type { Env } from './types';

const app = new Hono<{ Bindings: Env }>();

app.use('*', async (c, next) => {
  const allowed = (c.env.ALLOWED_ORIGINS || '*')
    .split(',')
    .map((o) => o.trim())
    .filter(Boolean);

  const middleware = cors({
    origin: (origin) => {
      if (!origin || allowed.includes('*') || allowed.includes(origin)) {
        return origin || '*';
      }
      return '';
    },
    allowMethods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowHeaders: [
      'Content-Type',
      'Authorization',
      'X-Device-Id',
      'X-Turnstile-Token',
      'Idempotency-Key',
      'If-None-Match',
    ],
    exposeHeaders: ['ETag', 'X-Meta-Version', 'Retry-After'],
    maxAge: 86400,
  });

  return middleware(c, next);
});

app.get('/health', (c) =>
  c.json({
    ok: true,
    service: 'unipulse-edge-api',
    environment: c.env.ENVIRONMENT,
    timestamp: new Date().toISOString(),
  }),
);

app.route('/v1', publicRoutes);
app.route('/v1/admin', adminRoutes);

app.onError((err, c) => {
  console.error('Worker Error:', err);
  return c.json(
    {
      error: 'Internal Server Error',
      message: c.env.ENVIRONMENT === 'production' ? 'Unexpected edge error' : err.message,
    },
    500,
  );
});

export default app;
