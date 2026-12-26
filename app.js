const $ = id => document.getElementById(id);
const tabs = ["home", "games", "license", "reset"];
function show() {
  const t = tabs.includes(location.hash.slice(1)) ? location.hash.slice(1) : "home";
  tabs.forEach(x => $(x).hidden = x !== t);
  document.querySelectorAll("nav button").forEach(b => b.classList.toggle("on", b.dataset.t === t));
}
document.querySelectorAll("nav button").forEach(b => b.onclick = () => location.hash = b.dataset.t);
addEventListener("hashchange", show); show();
$("dc").href = SITE.discord;
const line = SITE.loaderUrl && `loadstring(game:HttpGet("${SITE.loaderUrl}"))()`;
$("loader").textContent = line || "Loader link not set yet";
$("copy").hidden = !line;
$("copy").onclick = () => navigator.clipboard.writeText(line).then(() => $("copy").textContent = "Copied");
fetch("/api/games").then(r => r.ok ? r.json() : Promise.reject()).then(games => {
  const cards = games.map(g => {
    const card = Object.assign(document.createElement("div"), { className: "game" });
    const img = Object.assign(document.createElement("img"), { alt: "", src: g.icon || "" });
    img.onerror = () => img.style.visibility = "hidden";
    card.append(img, Object.assign(document.createElement("b"), { textContent: g.name }));
    return card;
  });
  $("list").replaceChildren(...cards);
  $("search").oninput = () => cards.forEach(c => c.hidden = !c.textContent.toLowerCase().includes($("search").value.toLowerCase()));
}).catch(() => $("list").textContent = "Couldn't load the game list.");

$("rbtn").onclick = async () => {
  const msg = $("rmsg"), btn = $("rbtn");
  msg.textContent = "Checking..."; btn.disabled = true;
  try {
    const r = await fetch("/api/reset", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ key: $("rkey").value }) });
    const j = await r.json();
    msg.textContent = j.message || j.error || "Something went wrong";
  } catch { msg.textContent = "Can't reach the server, try again"; }
  btn.disabled = false;
};
