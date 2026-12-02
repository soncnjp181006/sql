import mysql from 'mysql2/promise';
import { serverConfig, testDatabaseName } from '../src/env.js';
import { migrate } from '../src/schema.js';

/** Tên database riêng cho từng file test để chạy song song không đụng nhau. */
export function testDbName(suffix) {
  return `${testDatabaseName}_${suffix}`;
}

/** Tạo database test sạch và nạp 001_tables.sql + 002_foreign_keys.sql. */
export async function prepareDatabase(suffix) {
  const name = testDbName(suffix);
  const connection = await mysql.createConnection(serverConfig);
  try {
    await migrate(connection, name);
  } finally {
    await connection.end();
  }
  return name;
}

export async function dropDatabase(suffix) {
  const name = testDbName(suffix);
  const connection = await mysql.createConnection(serverConfig);
  try {
    await connection.query(`DROP DATABASE IF EXISTS \`${name}\``);
  } finally {
    await connection.end();
  }
}

export function createTestPool(name) {
  return mysql.createPool({
    ...serverConfig,
    database: name,
    connectionLimit: 4,
    dateStrings: true,
  });
}
