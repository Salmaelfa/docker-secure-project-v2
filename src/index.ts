import express, { Request, Response, NextFunction } from 'express';
import { createLogger, format, transports } from 'winston';
import promClient from 'prom-client';

// Configuration du logger structuré
const logger = createLogger({
  level: process.env.LOG_LEVEL || 'info',
  format: format.combine(
    format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss' }),
    format.errors({ stack: true }),
    format.json()
  ),
  transports: [
    new transports.Console({
      format: format.combine(
        format.colorize(),
        format.printf(({ timestamp, level, message, ...meta }) => {
          return `${timestamp} [${level}]: ${message} ${Object.keys(meta).length ? JSON.stringify(meta) : ''}`;
        })
      )
    })
  ]
});

// Configuration Prometheus
const register = new promClient.Registry();
promClient.collectDefaultMetrics({ register });

const httpRequestDuration = new promClient.Histogram({
  name: 'http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['method', 'route', 'status_code'],
  registers: [register]
});

const httpRequestTotal = new promClient.Counter({
  name: 'http_requests_total',
  help: 'Total number of HTTP requests',
  labelNames: ['method', 'route', 'status_code'],
  registers: [register]
});

// Application Express
const app = express();
const PORT = parseInt(process.env.PORT || '3000', 10);

app.use(express.json());

// Middleware de logging et métriques
app.use((req: Request, res: Response, next: NextFunction) => {
  const start = Date.now();
  
  res.on('finish', () => {
    const duration = (Date.now() - start) / 1000;
    const route = req.route ? req.route.path : req.path;
    
    httpRequestDuration.labels(req.method, route, res.statusCode.toString()).observe(duration);
    httpRequestTotal.labels(req.method, route, res.statusCode.toString()).inc();
    
    logger.info('HTTP Request', {
      method: req.method,
      path: req.path,
      statusCode: res.statusCode,
      duration: `${duration.toFixed(3)}s`,
      userAgent: req.get('user-agent')
    });
  });
  
  next();
});

// Routes
app.get('/', (req: Request, res: Response) => {
  res.json({
    service: 'Application Docker Sécurisée',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
    features: [
      'Multi-stage build',
      'Distroless base image',
      'SBOM generation',
      'Cryptographic signature',
      'SLSA 3 compliance',
      'Vulnerability scanning'
    ]
  });
});

app.get('/health', (req: Request, res: Response) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    memory: process.memoryUsage()
  });
});

app.get('/metrics', async (req: Request, res: Response) => {
  res.set('Content-Type', register.contentType);
  res.end(await register.metrics());
});

// Gestion des erreurs
app.use((err: Error, req: Request, res: Response, next: NextFunction) => {
  logger.error('Unhandled error', { 
    error: err.message, 
    stack: err.stack,
    path: req.path 
  });
  res.status(500).json({ 
    error: 'Internal server error',
    timestamp: new Date().toISOString()
  });
});

// Route 404
app.use((req: Request, res: Response) => {
  res.status(404).json({ 
    error: 'Not found',
    path: req.path 
  });
});

// Démarrage du serveur
const server = app.listen(PORT, '0.0.0.0', () => {
  logger.info('Serveur démarré avec succès', {
    port: PORT,
    nodeVersion: process.version,
    environment: process.env.NODE_ENV || 'production'
  });
  logger.info('Application sécurisée avec SBOM, signature et SLSA 3');
});

// Gestion propre de l'arrêt
const gracefulShutdown = (signal: string) => {
  logger.info(`Signal ${signal} reçu, arrêt gracieux en cours...`);
  server.close(() => {
    logger.info('Serveur arrêté proprement');
    process.exit(0);
  });
  
  // Force l'arrêt après 10 secondes
  setTimeout(() => {
    logger.error('Arrêt forcé après timeout');
    process.exit(1);
  }, 10000);
};

process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));
