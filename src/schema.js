import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { serverConfig, databaseName, projectRoot } from './env.js';

export const SCHEMA_FILES = ['001_tables.sql', '002_foreign_keys.sql', '005_auth_procedures.sql'];

/**
 * Tách file .sql thành từng câu lệnh, hỗ trợ DELIMITER (cho Stored Procedure)
 * và bỏ qua ký tự phân cách nằm trong chuỗi hoặc ghi chú --, /* ... *\/.
 */
export function splitStatements(sql) {
  const statements = [];
  let current = '';
  let quote = null;
  let delimiter = ';';

  for (let i = 0; i < sql.length; i += 1) {
    const ch = sql[i];

    if (quote) {
      current += ch;
      if (ch === '\\') {
        i += 1;
        current += sql[i] ?? '';
      } else if (ch === quote) {
        quote = null;
      }
      continue;
    }

    if (current.trim() === '' && /^DELIMITER\s+(\S+)/i.test(sql.slice(i, i + 64))) {
      const match = sql.slice(i).match(/^DELIMITER\s+(\S+)[^\r\n]*/i);
      delimiter = match[1];
      i += match[0].length - 1;
      current = '';
      continue;
    }

    if (ch === "'" || ch === '"' || ch === '`') {
      quote = ch;
      current += ch;
      continue;
    }

    if (ch === '-' && sql[i + 1] === '-') {
      while (i < sql.length && sql[i] !== '\n') i += 1;
      current += '\n';
      continue;
    }

    if (ch === '/' && sql[i + 1] === '*') {
      i += 2;
      while (i < sql.length && !(sql[i] === '*' && sql[i + 1] === '/')) i += 1;
      i += 1;
      continue;
    }

    if (sql.startsWith(delimiter, i)) {
      const statement = current.trim();
      if (statement) statements.push(statement);
      current = '';
      i += delimiter.length - 1;
      continue;
    }

    current += ch;
  }

  const tail = current.trim();
  if (tail) statements.push(tail);

  return statements;
}

/** Chạy toàn bộ câu lệnh của một file .sql trên connection đã mở. */
export async function applySqlFile(connection, file) {
  const sql = readFileSync(join(projectRoot, file), 'utf8');
  const statements = splitStatements(sql);
  for (const statement of statements) {
    try {
      await connection.query(statement);
    } catch (error) {
      const head = statement.slice(0, 120).replace(/\s+/g, ' ');
      error.message = `${file}: ${error.message}\n  -> ${head}...`;
      throw error;
    }
  }
  return statements.length;
}

/** Tạo database rỗng (utf8mb4_bin) rồi nạp schema. */
export async function migrate(connection, name) {
  await connection.query(`DROP DATABASE IF EXISTS \`${name}\``);
  await connection.query(
    `CREATE DATABASE \`${name}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_bin`,
  );
  await connection.query(`USE \`${name}\``);
  for (const file of SCHEMA_FILES) {
    await applySqlFile(connection, file);
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const mysqld = await import('mysql2/promise');
  const target = process.argv[2] || databaseName;
  const connection = await mysqld.default.createConnection(serverConfig);
  try {
    console.log(`Đang nạp schema vào database "${target}"...`);
    await migrate(connection, target);
    const [[{ tables }]] = await connection.query(
      'SELECT COUNT(*) AS tables FROM information_schema.tables WHERE table_schema = ?',
      [target],
    );
    const [[{ fks }]] = await connection.query(
      `SELECT COUNT(*) AS fks FROM information_schema.table_constraints
       WHERE constraint_type = 'FOREIGN KEY' AND table_schema = ?`,
      [target],
    );
    console.log(`Xong: ${tables} bảng, ${fks} khóa ngoại.`);
  } finally {
    await connection.end();
  }
}
