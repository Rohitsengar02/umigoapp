import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { codeFor, validCode, Referrals, REFERRAL_MAX } from './referrals.js';

const fresh = () => join(mkdtempSync(join(tmpdir(), 'ref-')), 'r.jsonl');

test('codes are unique, valid and match the app', () => {
  assert.equal(codeFor('u123456'), 'UMIB2RP4'); // same value in test/referral_test.dart
  assert.equal(codeFor('nope'), '');
  const seen = new Set();
  for (let n = 100000; n < 1000000; n += 37) {
    const c = codeFor(`u${n}`);
    assert.ok(validCode(c));
    seen.add(c);
  }
  assert.equal(seen.size, Math.ceil(900000 / 37));
});

test('a friend counts once, survives a restart, own code refused', () => {
  const f = fresh();
  const r = new Referrals(f);
  const code = codeFor('u100001');
  r.claim({ code, userId: 'u200002', name: 'Neha' });
  r.claim({ code, userId: 'u200002', name: 'Neha' });
  r.claim({ code: codeFor('u300003'), userId: 'u200002', name: 'Neha' });
  assert.throws(() => r.claim({ code, userId: 'u100001' }));
  assert.throws(() => r.claim({ code: 'UMIAAAAA', userId: 'u200009' }));
  assert.deepEqual(new Referrals(f).friends({ userId: 'u100001' }).friends.map((x) => x.name), ['Neha']);
  assert.equal(r.friends({ userId: 'u300003' }).friends.length, 0);
});

test('limit and account deletion', () => {
  const f = fresh();
  const r = new Referrals(f);
  const code = codeFor('u100001');
  for (let i = 0; i < REFERRAL_MAX; i++) r.claim({ code, userId: `u${400000 + i}`, name: 'x' });
  assert.throws(() => r.claim({ code, userId: 'u500000' }), { code: 409 });
  r.forget('u400000');
  assert.equal(new Referrals(f).friends({ userId: 'u100001' }).friends.length, REFERRAL_MAX - 1);
  r.forget('u100001');
  assert.equal(new Referrals(f).joins.size, 0);
});
