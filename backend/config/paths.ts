import path from 'path';
import fs from 'fs';
import os from 'os';

export function getUploadDir(): string {
  const tmpUploadDir = path.join(os.tmpdir(), 'sportbook-uploads');
  if (!fs.existsSync(tmpUploadDir)) {
    fs.mkdirSync(tmpUploadDir, { recursive: true });
  }
  return tmpUploadDir;
}
