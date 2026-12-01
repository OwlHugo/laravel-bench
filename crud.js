// Mistura de CRUD: lista, cria, le, atualiza e apaga
import http from 'k6/http';
import { check } from 'k6';

const BASE = __ENV.BASE || 'http://localhost:8001';
const H = { headers: { 'Content-Type': 'application/json', Accept: 'application/json' } };

export const options = {
  scenarios: {
    carga: {
      executor: 'constant-vus',
      vus: Number(__ENV.VUS || 50),
      duration: __ENV.DUR || '30s',
    },
  },
  summaryTrendStats: ['avg', 'p(95)', 'p(99)', 'max'],
};

export default function () {
  const c = http.post(`${BASE}/api/posts`, JSON.stringify({ title: 'Teste', body: 'Corpo do post de teste' }), H);
  check(c, { criado: (r) => r.status === 201 });
  const id = c.json('id');
  check(http.get(`${BASE}/api/posts/${id}`, H), { lido: (r) => r.status === 200 });
  check(http.put(`${BASE}/api/posts/${id}`, JSON.stringify({ title: 'Editado', body: 'Novo corpo' }), H), { editado: (r) => r.status === 200 });
  check(http.get(`${BASE}/api/posts`, H), { lista: (r) => r.status === 200 });
  check(http.del(`${BASE}/api/posts/${id}`, null, H), { apagado: (r) => r.status === 204 });
}
