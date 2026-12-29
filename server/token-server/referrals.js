// Refer & earn: who joined with whose invite code.
//
// A code is worked out from the user id, the same way as lib/data/referral.dart
// (keep the two in step), so codes need no table of their own. Joins are kept in
// memory and as JSON lines. On a free host with no disk they reset on restart; the
// friend's phone repeats its claim on every start, which fills them in again.
import { appendFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';

export const REFERRAL_MAX = 50; // friends one person is paid for
const ABC = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const check = (d) => (d[0] + d[1] * 3 + d[2] * 5 + d[3] * 7 + 11) % 32;
const bad = (msg, code = 400) => Object.assign(new Error(msg), { code });

export function codeFor(userId) {
  const m = /^u(\d{6})$/.exec(String(userId ?? ''));
  if (!m) return '';
  let x = (Number(m[1]) * 477211 + 123457) % 1048576;
  const d = [];
  for (let i = 0; i < 4; i++) {
    d.push(x % 32);
    x = Math.floor(x / 32);
  }
  return `UMI${d.map((v) => ABC[v]).join('')}${ABC[check(d)]}`;
}

export function validCode(code) {
  if (!/^UMI.{5}$/.test(code)) return false;
  const d = [...code.slice(3)].map((c) => ABC.indexOf(c));
  return !d.includes(-1) && d[4] === check(d);
}

export class Referrals {
  constructor(file) {
    this.file = file;
    this.joins = new Map(); // friend id -> {code, id, name, at}
    try {
      for (const l of readFileSync(file, 'utf8').split('\n').filter(Boolean)) {
        const j = JSON.parse(l);
        this.joins.set(j.id, j);
      }
    } catch {
      /* nothing stored yet */
    }
  }

  of(code) {
    return [...this.joins.values()].filter((j) => j.code === code).sort((a, b) => a.at - b.at);
  }

  /** A new user says whose code they signed up with. Only their first claim counts. */
  claim({ code, userId, name }) {
    const c = String(code ?? '').toUpperCase();
    const mine = codeFor(userId);
    if (!mine) throw bad('userId is required');
    if (!validCode(c)) throw bad('unknown invite code');
    if (c === mine) throw bad('you cannot use your own code');
    if (this.joins.has(userId)) return { ok: true };
    if (this.of(c).length >= REFERRAL_MAX) throw bad('this code has reached its limit', 409);
    const j = { code: c, id: userId, name: String(name ?? '').replace(/[|\n]/g, ' ').trim().slice(0, 30) || 'Friend', at: Date.now() };
    this.joins.set(userId, j);
    try {
      mkdirSync(dirname(this.file), { recursive: true });
      appendFileSync(this.file, JSON.stringify(j) + '\n');
    } catch (e) {
      console.error('could not write', this.file, e.message);
    }
    return { ok: true };
  }

  /** Friends who joined with this user's code. */
  friends({ userId }) {
    const mine = codeFor(userId);
    if (!mine) throw bad('userId is required');
    return { friends: this.of(mine).map(({ id, name, at }) => ({ id, name, at })) };
  }

  /** Account deletion: forget this user's own join and the joins made with their code. */
  forget(userId) {
    const mine = codeFor(userId);
    let changed = this.joins.delete(userId);
    for (const [id, j] of this.joins) if (mine && j.code === mine) changed = this.joins.delete(id);
    if (!changed) return;
    try {
      writeFileSync(this.file, [...this.joins.values()].map((j) => JSON.stringify(j) + '\n').join(''));
    } catch {
      /* nothing stored yet */
    }
  }
}
