const redis = require("./_redis");
module.exports = async (req, res) => {
  if (req.method !== "POST") return res.status(405).end();
  try {
    const { key, hwid } = req.body || {};
    const no = reason => res.status(200).json({ valid: false, reason });
    if (!/^XQI(-[A-Z0-9]{4}){3}$/.test(key) || typeof hwid !== "string" || hwid.length < 4 || hwid.length > 200) return no("bad_request");
    if (!await redis("GET", "key:" + key)) return no("invalid_or_expired");
    await redis("SET", "hw:" + key, hwid, "NX"); // first device claims the key
    if (await redis("GET", "hw:" + key) !== hwid) return no("hwid_mismatch");
    res.status(200).json({ valid: true });
  } catch (e) { console.error(e); res.status(500).json({ error: "server" }); }
};
