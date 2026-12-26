const redis = require("./_redis");
const COOLDOWN_DAYS = 5;
const COOLDOWN = COOLDOWN_DAYS * 86400;
const KEY_RE = /^[A-Z]{3,12}(-[A-Z0-9]{4}){3}$/;

const span = s => {
  const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.ceil(s % 3600 / 60);
  return d ? `${d}d ${h}h` : h ? `${h}h ${m}m` : `${Math.max(m, 1)}m`;
};

module.exports = async (req, res) => {
  res.setHeader("Cache-Control", "no-store");
  if (req.method !== "POST") return res.status(405).end();
  try {
    const ip = "rfail:" + (req.headers["x-real-ip"] || req.headers["x-forwarded-for"] || "unknown");
    if (Number(await redis("GET", ip)) >= 10) return res.status(429).json({ error: "Too many tries, wait 15 minutes" });
    const bad = async error => { await redis("INCR", ip); await redis("EXPIRE", ip, 900); return res.status(400).json({ error }); };

    const key = String((req.body || {}).key || "").replace(/\s+/g, "").toUpperCase();
    if (!KEY_RE.test(key)) return bad("Wrong key format");
    const stored = await redis("GET", "key:" + key);
    if (!stored) return bad("Key is invalid or expired");
    let meta = {};
    try { meta = JSON.parse(stored) || {}; } catch {}
    if (meta.exp && meta.exp <= Math.floor(Date.now() / 1000)) return bad("Key is invalid or expired");
    if (meta.lock === false) return res.status(400).json({ error: "This key has no device lock, nothing to reset" });

    const linked = Number(await redis("SCARD", "hws:" + key)) + (await redis("GET", "hw:" + key) ? 1 : 0);
    if (!linked) return res.status(200).json({ message: "No device is linked to this key yet, nothing to reset" });

    const claimed = await redis("SET", "rl:" + key, String(Date.now()), "EX", COOLDOWN, "NX");
    if (!claimed) {
      const left = Number(await redis("TTL", "rl:" + key));
      return res.status(429).json({ error: `You can reset again in ${span(left > 0 ? left : COOLDOWN)}` });
    }
    await redis("DEL", "hw:" + key, "hws:" + key);
    res.status(200).json({ message: `Device unlinked. Run the loader on your new device. Next reset in ${COOLDOWN_DAYS} days.` });
  } catch (e) { console.error(e); res.status(500).json({ error: "Server error, try again later" }); }
};
