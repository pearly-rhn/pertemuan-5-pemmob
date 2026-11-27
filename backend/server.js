// Mock REST API Node.js (Express) - data in-memory
// Jalankan: npm install && npm start  -> http://localhost:3000
const express = require('express');
const cors = require('cors');

const N = 371;
const USER_ID = 1499 + N;  // 1870
const ADMIN_ID = 792 + N;  // 1163

const db = {
  users: [
    { id: 1, name: 'Budi Santoso', email: 'budi@mail.com', city: 'Jakarta' },
    { id: 2, name: 'Siti Aminah', email: 'siti@mail.com', city: 'Bandung' },
  ],
  admins: [
    { id: 1, name: 'Admin Satu', email: 'admin1@mail.com', department: 'IT' },
    { id: ADMIN_ID, name: 'Admin NIM 371', email: 'admin371@mail.com', department: 'Akademik' },
    { id: ADMIN_ID + 1, name: 'Admin Dua', email: 'admin2@mail.com', department: 'Keuangan' },
  ],
};

const app = express();
app.use(cors());
app.use(express.json());

function crud(resource, allowed) {
  const list = () => db[resource];
  const find = (id) => list().find((x) => x.id === Number(id));

  app.get(`/${resource}`, (req, res) => res.json(list()));

  app.get(`/${resource}/:id`, (req, res) => {
    const item = find(req.params.id);
    item ? res.json(item) : res.status(404).json({ message: 'Not found' });
  });

  app.delete(`/${resource}/:id`, (req, res) => {
    const item = find(req.params.id);
    if (!item) return res.status(404).json({ message: 'Not found' });
    db[resource] = list().filter((x) => x !== item);
    res.json({ message: 'Deleted', id: item.id });
  });

  if (allowed.write) {
    app.post(`/${resource}`, (req, res) => {
      const id = Number(req.body.id) || Date.now();
      if (find(id)) return res.status(409).json({ message: 'ID sudah ada' });
      const item = { ...req.body, id };
      list().push(item);
      res.status(201).json(item);
    });
    const update = (req, res) => {
      const item = find(req.params.id);
      if (!item) return res.status(404).json({ message: 'Not found' });
      Object.assign(item, req.body, { id: item.id });
      res.json(item);
    };
    app.put(`/${resource}/:id`, update);
    app.patch(`/${resource}/:id`, update);
  }
}

crud('users', { write: true });
crud('admins', { write: false });

app.listen(3000, () => console.log(`API jalan di http://localhost:3000 (userId=${USER_ID}, adminId=${ADMIN_ID})`));
