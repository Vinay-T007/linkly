import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 5,
  duration: '1m',
  thresholds: {
    http_req_failed: ['rate<0.01'],     // under 1% errors
    http_req_duration: ['p(95)<500'],   // 95% under 500 ms
  },
};

export default function () {
  const res = http.get('http://127.0.0.1:8080/readyz'); // checks DB and Redis too
  check(res, { 'status is 200': (r) => r.status === 200 });
  sleep(1);
}
