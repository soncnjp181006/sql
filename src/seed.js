import { pathToFileURL } from 'node:url';
import mysql from 'mysql2/promise';
import { serverConfig, databaseName } from './env.js';
import { applySqlFile } from './schema.js';

/** Nạp dữ liệu mẫu 003_seed_data.sql vào database đã migrate. */
export async function seedDatabase(connection, target = databaseName) {
  await connection.query(`USE \`${target}\``);
  return applySqlFile(connection, '003_seed_data.sql');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const target = process.argv[2] || databaseName;
  const connection = await mysql.createConnection(serverConfig);
  try {
    console.log(`Đang nạp dữ liệu mẫu vào database "${target}"...`);
    const count = await seedDatabase(connection, target);
    console.log(`Xong: đã chạy ${count} câu lệnh từ 003_seed_data.sql.`);
  } finally {
    await connection.end();
  }
}
