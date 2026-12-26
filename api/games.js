// Universe IDs picked from Config.Scripts in xQi-Loader.lua
const IDS = [10776692342,2862098693,10774764208,5750914919,4777817887,10769563057,9051406594,66654135,10563114921,9187332740,10035204815,10526853622,10766957927,10768652372,9224753153,10684750879,10148749921,10766620257,10765938934];
module.exports = async (req, res) => {
  try {
    const r = await fetch("https://games.roblox.com/v1/games?universeIds=" + IDS.join(","));
    if (!r.ok) throw new Error(r.status);
    const { data } = await r.json();
    const t = await fetch("https://thumbnails.roblox.com/v1/games/icons?size=150x150&format=Png&universeIds=" + IDS.join(","));
    const icons = new Map(t.ok ? (await t.json()).data.map(i => [i.targetId, i.imageUrl]) : []);
    res.setHeader("Cache-Control", "s-maxage=3600");
    res.status(200).json(data.map(g => ({ name: g.name, icon: icons.get(g.id) })));
  } catch { res.status(502).json({ error: "roblox_unavailable" }); }
};
