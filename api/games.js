// Universe IDs picked from Config.Scripts in xQi-Loader.lua
const IDS = [10776692342,2862098693,10774764208,5750914919,4777817887,10769563057,9051406594,66654135,10563114921,9187332740,10035204815,10526853622,10766957927,10768652372,9224753153,10684750879,10148749921,10766620257,10765938934];
module.exports = async (req, res) => {
  try {
    const r = await fetch("https://games.roblox.com/v1/games?universeIds=" + IDS.join(","));
    if (!r.ok) throw new Error(r.status);
    const { data } = await r.json();
    res.setHeader("Cache-Control", "s-maxage=3600");
    res.status(200).json(data.map(g => g.name));
  } catch { res.status(502).json({ error: "roblox_unavailable" }); }
};
