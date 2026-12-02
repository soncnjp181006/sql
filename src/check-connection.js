import mysql from 'mysql2/promise';
import { serverConfig, databaseName } from './env.js';

const bar = '-'.repeat(52);

try {
  const connection = await mysql.createConnection(serverConfig);
  try {
    const [[info]] = await connection.query(
      'SELECT VERSION() AS version, CURRENT_USER() AS user, @@character_set_server AS charset',
    );
    console.log(bar);
    console.log(`Kết nối MySQL thành công: ${serverConfig.host}:${serverConfig.port}`);
    console.log(`  user    : ${info.user}`);
    console.log(`  version : ${info.version}`);
    console.log(`  charset : ${info.charset}`);
    console.log(bar);

    const [databases] = await connection.query('SHOW DATABASES');
    console.log(`Có ${databases.length} database trên server.`);

    const [found] = await connection.query(
      'SELECT COUNT(*) AS tables FROM information_schema.tables WHERE table_schema = ?',
      [databaseName],
    );
    if (found[0].tables === 0) {
      console.log(`Database "${databaseName}" chưa có bảng. Chạy: npm run db:migrate`);
    } else {
      console.log(`Database "${databaseName}": ${found[0].tables} bảng.`);
    }
  } finally {
    await connection.end();
  }
} catch (error) {
  console.error(`Không kết nối được MySQL (${serverConfig.host}:${serverConfig.port}).`);
  console.error(`  lỗi: ${error.code || ''} ${error.message}`);
  console.error('  kiểm tra lại DB_USER / DB_PASSWORD trong file .env');
  process.exitCode = 1;
}
