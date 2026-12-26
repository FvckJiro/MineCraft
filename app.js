const $ = id => document.getElementById(id);
const tabs = ["home", "games", "license"];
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
fetch("/api/games").then(r => r.ok ? r.json() : Promise.reject()).then(names => {
  $("list").replaceChildren(...names.map(n => Object.assign(document.createElement("div"), { className: "card", textContent: n })));
}).catch(() => $("list").textContent = "Couldn't load the game list.");
