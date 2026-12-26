const crypto = require("crypto");
const redis = require("./_redis");
const sha = s => crypto.createHash("sha256").update(String(s)).digest();
const ABC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const UNITS = { minutes: 60, hours: 3600, days: 86400 };
const part = () => Array.from({ length: 4 }, () => ABC[crypto.randomInt(ABC.length)]).join("");

module.exports = async (req, res) => {
  res.setHeader("Cache-Control", "no-store");
  if (req.method !== "POST") return res.status(405).end();
  try {
    const pass = process.env.ADMIN_PASSWORD || "";
    if (pass.length < 16) return res.status(500).json({ error: "Set ADMIN_PASSWORD (16+ characters)" });
    const fail = "fail:" + (req.headers["x-real-ip"] || "unknown");
    if (Number(await redis("GET", fail)) >= 5) return res.status(429).json({ error: "Locked for 15 minutes" });
    if (!crypto.timingSafeEqual(sha(req.headers.authorization || ""), sha(pass))) {
      await redis("INCR", fail); await redis("EXPIRE", fail, 900);
      return res.status(401).json({ error: "Wrong password" });
    }
    const { action, key, days, amount, unit, prefix, note, lock, limit } = req.body || {};
    if (action === "create") {
      const mult = UNITS[unit || "days"];
      const n = Number(amount !== undefined ? amount : days);
      if (!mult || !Number.isInteger(n) || n < 0 || n * mult > 3650 * 86400) return res.status(400).json({ error: "Duration must be a whole number, 0 = lifetime, max 3650 days" });
      const pre = String(prefix || "AOZORA").trim().toUpperCase();
      if (!/^[A-Z]{3,12}$/.test(pre)) return res.status(400).json({ error: "Prefix must be 3-12 letters (A-Z)" });
      const k = `${pre}-${part()}-${part()}-${part()}`;
      const exp = n ? Math.floor(Date.now() / 1000) + n * mult : 0;
      const lim = limit === undefined ? 1 : Number(limit);
      if (!Number.isInteger(lim) || lim < 1 || lim > 50) return res.status(400).json({ error: "Device limit must be 1-50" });
      const value = JSON.stringify({ exp, note: String(note || "").slice(0, 100), lock: lock !== false, limit: lim });
      await redis("SET", "key:" + k, value, ...(exp ? ["EXAT", exp] : []));
      await redis("SADD", "keys", k);
      return res.status(200).json({ key: k });
    }
    if (action === "revoke") { await redis("DEL", "key:" + key, "hw:" + key, "hws:" + key, "rl:" + key); await redis("SREM", "keys", key); }
    else if (action === "reset") await redis("DEL", "hw:" + key, "hws:" + key);
    else if (action !== "list") return res.status(400).json({ error: "Unknown action" });
    const list = [];
    for (const k of await redis("SMEMBERS", "keys")) {
      const v = await redis("GET", "key:" + k);
      if (v) {
        const meta = JSON.parse(v);
        const devices = Number(await redis("SCARD", "hws:" + k)) + (await redis("GET", "hw:" + k) ? 1 : 0);
        list.push({ key: k, ...meta, lock: meta.lock !== false, limit: meta.limit || 1, devices });
      } else { await redis("SREM", "keys", k); await redis("DEL", "hw:" + k, "hws:" + k, "rl:" + k); }
    }
    res.status(200).json({ list });
  } catch (e) { console.error(e); res.status(500).json({ error: "Server error: check the database setup (" + String((e && e.message) || e).slice(0, 120) + ")" }); }
};
