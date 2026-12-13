import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const dataDir = path.resolve(__dirname, '..', 'data');
const file = path.join(dataDir, 'db.json');

if (fs.existsSync(file)) {
  fs.unlinkSync(file);
  console.log('Removed', file);
} else {
  console.log('No database file found at', file);
}
console.log('Restart the server to reseed demo data.');
