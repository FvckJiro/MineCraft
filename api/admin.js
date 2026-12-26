const crypto = require("crypto");
const redis = require("./_redis");
const sha = s => crypto.createHash("sha256").update(String(s)).digest();
const ABC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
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
    const { action, key, days, note } = req.body || {};
    if (action === "create") {
      const d = Number(days);
      if (!Number.isInteger(d) || d < 0 || d > 3650) return res.status(400).json({ error: "Days must be 0-3650" });
      const k = `XQI-${part()}-${part()}-${part()}`;
      const exp = d ? Math.floor(Date.now() / 1000) + d * 86400 : 0;
      const value = JSON.stringify({ exp, note: String(note || "").slice(0, 100) });
      await redis("SET", "key:" + k, value, ...(exp ? ["EXAT", exp] : []));
      await redis("SADD", "keys", k);
      return res.status(200).json({ key: k });
    }
    if (action === "revoke") { await redis("DEL", "key:" + key, "hw:" + key); await redis("SREM", "keys", key); }
    else if (action === "reset") await redis("DEL", "hw:" + key);
    else if (action !== "list") return res.status(400).json({ error: "Unknown action" });
    const list = [];
    for (const k of await redis("SMEMBERS", "keys")) {
      const v = await redis("GET", "key:" + k);
      if (v) list.push({ key: k, ...JSON.parse(v), bound: !!(await redis("GET", "hw:" + k)) });
      else { await redis("SREM", "keys", k); await redis("DEL", "hw:" + k); }
    }
    res.status(200).json({ list });
  } catch (e) { console.error(e); res.status(500).json({ error: "Server error: check the database setup" }); }
};
