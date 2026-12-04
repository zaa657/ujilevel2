import express, { Request, Response, NextFunction } from 'express';
import cors from 'cors';
import dotenv from 'dotenv';

import { getUploadDir } from './config/paths';
import { openApiSpec, renderSwaggerHtml } from './config/swagger';
import authRoutes from './routes/authRoutes';
import kategoriRoutes from './routes/kategoriRoutes';
import lapanganRoutes from './routes/lapanganRoutes';
import bookingRoutes from './routes/bookingRoutes';

dotenv.config();

const app = express();
const PORT = Number(process.env.PORT) || 5000;

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.use('/uploads', express.static(getUploadDir()));

app.get('/', (_req: Request, res: Response) => {
  res.status(200).json({
    success: true,
    message: 'SportBook REST API',
    docs: '/api-docs',
    openapi: '/openapi.json',
  });
});

app.get('/openapi.json', (_req: Request, res: Response) => {
  res.status(200).json(openApiSpec);
});

app.get('/api-docs', (_req: Request, res: Response) => {
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.status(200).send(renderSwaggerHtml());
});

app.use('/api/auth', authRoutes);
app.use('/api/kategori', kategoriRoutes);
app.use('/api/lapangan', lapanganRoutes);
app.use('/api/bookings', bookingRoutes);

app.use((req: Request, res: Response) => {
  res.status(404).json({
    success: false,
    message: `Route ${req.method} ${req.originalUrl} tidak ditemukan`,
  });
});

app.use((err: Error, _req: Request, res: Response, _next: NextFunction) => {
  console.error('[Error]', err);
  res.status(500).json({
    success: false,
    message: 'Internal server error',
  });
});

if (require.main === module) {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server listening on port ${PORT}`);
  });
}

export default app;
