import mysql from 'mysql2/promise';
import { serverConfig, databaseName } from './env.js';

export function createConnection(database = databaseName) {
  return mysql.createConnection({ ...serverConfig, database, dateStrings: true });
}

export function createPool(database = databaseName) {
  return mysql.createPool({
    ...serverConfig,
    database,
    waitForConnections: true,
    connectionLimit: 5,
    dateStrings: true,
  });
}

/** Chạy một câu truy vấn trên pool/connection có sẵn. */
export async function query(pool, sql, params = []) {
  const [rows] = await pool.query(sql, params);
  return rows;
}

/** Chạy nhiều câu lệnh trong một transaction, tự rollback khi lỗi. */
export async function withTransaction(pool, work) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const result = await work(conn);
    await conn.commit();
    return result;
  } catch (error) {
    await conn.rollback();
    throw error;
  } finally {
    conn.release();
  }
}
