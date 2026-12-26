const redis = require("./_redis");
module.exports = async (req, res) => {
  if (req.method !== "POST") return res.status(405).end();
  try {
    const { key, hwid } = req.body || {};
    const no = reason => res.status(200).json({ valid: false, reason });
    if (!/^[A-Z]{3,12}(-[A-Z0-9]{4}){3}$/.test(key) || typeof hwid !== "string" || hwid.length < 4 || hwid.length > 200) return no("bad_request");
    const stored = await redis("GET", "key:" + key);
    if (!stored) return no("invalid_or_expired");
    let exp = 0;
    try { exp = Number(JSON.parse(stored).exp) || 0; } catch {}
    const now = Math.floor(Date.now() / 1000);
    if (exp && exp <= now) return no("invalid_or_expired"); // do not wait for Redis to evict it
    await redis("SET", "hw:" + key, hwid, "NX"); // first device claims the key
    if (await redis("GET", "hw:" + key) !== hwid) return no("hwid_mismatch");
    res.status(200).json({ valid: true, left: exp ? exp - now : null }); // seconds remaining, null = lifetime
  } catch (e) { console.error(e); res.status(500).json({ error: "server" }); }
};
