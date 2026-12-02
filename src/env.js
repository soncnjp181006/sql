import { existsSync } from 'node:fs';
import { join } from 'node:path';

const root = join(import.meta.dirname, '..');
const envFile = join(root, '.env');
if (existsSync(envFile)) {
  process.loadEnvFile(envFile);
}

const num = (value, fallback) => (value ? Number(value) : fallback);

export const serverConfig = {
  host: process.env.DB_HOST || '127.0.0.1',
  port: num(process.env.DB_PORT, 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  charset: 'utf8mb4',
  // MySQL 8 dùng caching_sha2_password; localhost không TLS nên cần lấy RSA key công khai.
  allowPublicKeyRetrieval: true,
};

export const databaseName = process.env.DB_NAME || 'restaurant_management';
export const testDatabaseName = process.env.DB_NAME_TEST || 'restaurant_management_test';

export const projectRoot = root;
