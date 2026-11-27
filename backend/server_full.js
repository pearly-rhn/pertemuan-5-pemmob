// REST API Node.js Tanpa Dependency Tambahan (Built-in HTTP Module)
// Jalankan langsung dengan: node server_full.js
// Mendukung kedua versi perhitungan NIM 20240801371:
// 1. N = 317 (Geser angka tengah 371 -> 317): ID User = 1816, ID Admin = 1109
// 2. N = 371 (3 digit terakhir asli)        : ID User = 1870, ID Admin = 1163

const http = require('http');
const PORT = 3000;

let db = {
  users: [
    { id: 1, name: 'Budi Santoso', email: 'budi@mail.com', city: 'Jakarta' },
    { id: 2, name: 'Siti Aminah', email: 'siti@mail.com', city: 'Bandung' },
  ],
  admins: [
    { id: 1, name: 'Admin Satu', email: 'admin1@mail.com', department: 'IT' },
    { id: 1109, name: 'Admin NIM 317 (Shafa)', email: 'admin317@mail.com', department: 'Sistem Informasi' },
    { id: 1163, name: 'Admin NIM 371 (Shafa)', email: 'admin371@mail.com', department: 'Akademik' },
    { id: 1164, name: 'Admin Dua', email: 'admin2@mail.com', department: 'Keuangan' },
  ],
};

function send(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  });
  res.end(JSON.stringify(data));
}

function readBody(req) {
  return new Promise((resolve) => {
    let body = '';
    req.on('data', (chunk) => (body += chunk));
    req.on('end', () => {
      try {
        resolve(body ? JSON.parse(body) : {});
      } catch (_) {
        resolve({});
      }
    });
  });
}

http
  .createServer(async (req, res) => {
    if (req.method === 'OPTIONS') {
      res.writeHead(204, {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type',
      });
      return res.end();
    }

    const url = new URL(req.url, `http://localhost:${PORT}`);
    const parts = url.pathname.replace(/^\/api/, '').split('/').filter(Boolean);
    const resource = parts[0];
    const id = parts[1] ? Number(parts[1]) : null;

    if (resource !== 'users' && resource !== 'admins') {
      return send(res, 200, { status: 'OK', endpoints: ['/users', '/admins'] });
    }

    const list = db[resource];

    if (req.method === 'GET' && id === null) return send(res, 200, list);

    if (req.method === 'GET' && id !== null) {
      const item = list.find((x) => Number(x.id) === id);
      return item ? send(res, 200, item) : send(res, 404, { message: 'Not found' });
    }

    if (req.method === 'POST' && id === null) {
      const body = await readBody(req);
      const newId = Number(body.id) || Date.now();
      const idx = list.findIndex((x) => Number(x.id) === newId);
      const item = { ...body, id: newId };
      if (idx >= 0) {
        list[idx] = item;
        return send(res, 200, item);
      }
      list.push(item);
      return send(res, 201, item);
    }

    if ((req.method === 'PUT' || req.method === 'PATCH') && id !== null) {
      const item = list.find((x) => Number(x.id) === id);
      if (!item) return send(res, 404, { message: 'Not found' });
      const body = await readBody(req);
      Object.assign(item, body, { id: item.id });
      return send(res, 200, item);
    }

    if (req.method === 'DELETE' && id !== null) {
      const item = list.find((x) => Number(x.id) === id);
      if (!item) return send(res, 404, { message: 'Not found' });
      db[resource] = list.filter((x) => Number(x.id) !== id);
      return send(res, 200, { message: 'Deleted', id });
    }

    return send(res, 405, { message: 'Method not allowed' });
  })
  .listen(PORT, () => {
    console.log(`API berjalan di http://localhost:${PORT} (Admin 1109 & 1163 siap)`);
  });
