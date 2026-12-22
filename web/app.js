"use strict";

const SLEEP_AFTER_SEC = 120;
const NIGHT_SLEEP_AFTER_SEC = 30;
const SNEEZE_KBPS = 1000;

const FACES = {
  happy:     { label: "Happy",     face: " (o)   (o)\n(=^_^=)\n  \\_o_/", sentence: "ana sa3eed gedan" },
  tired:     { label: "Tired",     face: " \\     /\n(=-_-=)~\n  -----", sentence: "el7a2ony" },
  hungry:    { label: "Hungry",    face: " (o)   (o)\n(>o<)\n  \\_o_/", sentence: "fen el akl ya weleya" },
  feverish:  { label: "Feverish",  face: " ~ (o) (o) ~\n(=O_O=)!\n  \\_o_/", sentence: "gaw 7ar nar" },
  scared:    { label: "Scared",    face: "/// (o) (o) ///\n(=0_0=)?\n  \\_o_/", sentence: "3am refa3y ana 5ayef" },
  worried:   { label: "Worried",   face: " (o)  /\n(=u_u)\n  \\_o/", sentence: "ya sater yarab fih 7war" },
  sleeping:  { label: "Sleeping",  face: " (o)   (o)  zZ\n(=-_-=)\n  \\_o_/", sentence: "e2flo el noor" },
  haunted:   { label: "Haunted",   face: " . (o)   (o) .\n(=x_x=)\n  \\_o_/", sentence: "yama" },
};

let currentMood = "";
let manualMood = null;
let manualUntil = 0;

function timeOfDay(hour) {
  if (hour >= 23 || hour < 5) return "night";
  if (hour < 12) return "morning";
  if (hour < 18) return "afternoon";
  return "evening";
}
const TIME_LINE = {
  night:     "It is night — Bomboclat curls up for a nap.",
  morning:   "Good morning! Bomboclat stretches its paws.",
  afternoon: "A normal day on this machine.",
  evening:   "Good evening! Bomboclat is getting cosy.",
};

const SOUND = {
  happy:    "sounds/happy.mp3",
  tired:    "sounds/tired.mp3",
  hungry:   "sounds/hungry.mp3",
  feverish: "sounds/feverish.mp3",
  scared:   "sounds/scared.mp3",
  worried:  "sounds/worried.mp3",
  sleeping: "sounds/sleeping.mp3",
  haunted:  "sounds/haunted.mp3",
};
let soundOn = true;
try { soundOn = localStorage.getItem("syspet-sound") !== "off"; } catch (e) { }
let player = null;
let lastAutoMood = "";
function stopSound() {
  if (player) { player.pause(); player = null; }
}
function playMood(mood) {
  stopSound();
  if (!soundOn || !SOUND[mood]) return;
  player = new Audio(SOUND[mood]);
  player.play().catch(() => { });
}
function showSoundButton() {
  const b = document.getElementById("sound-toggle");
  if (b) b.textContent = soundOn ? "🔊 Sound: on" : "🔇 Sound: off";
}

function parseCsv(text) {
  const lines = text.trim().split("\n").filter(Boolean);
  if (lines.length < 2) return [];
  const head = lines[0].split(",");
  return lines.slice(1).map(line => {
    const parts = line.split(","), row = {};
    head.forEach((h, i) => { row[h] = parts[i]; });
    return normalizeRow(row);
  });
}
function normalizeRow(r) {
  if (r.mem_percent === undefined && r.ram_percent !== undefined) r.mem_percent = r.ram_percent;
  if (r.load1 === undefined && r.load_1m !== undefined) r.load1 = r.load_1m;
  if (r.temp_c === undefined || r.temp_c === "NA" || r.temp_c === "") r.temp_c = "-1";
  if (r.timestamp && r.timestamp.includes("T")) {
    r.iso = r.iso || r.timestamp.replace("T", " ");
    r.timestamp = String(Math.floor(Date.parse(r.timestamp) / 1000));
  }
  if (!r.hostname) r.hostname = "this machine";
  return r;
}

function idleSeconds(rows) {
  let n = 0;
  for (let i = rows.length - 1; i >= 0 && num(rows[i], "cpu_percent") < 5 && num(rows[i], "load1") < 0.5; i--) n++;
  if (n === 0) return 0;
  return num(rows[rows.length - 1], "timestamp") - num(rows[rows.length - n], "timestamp") + 5;
}
const num = (row, key) => parseFloat(row[key] || "0") || 0;

function decideMood(m, guardAgeSec, prediction, period) {
  if (guardAgeSec !== null && guardAgeSec < 60) return "scared";
  if (m.temp_c >= 75 || (m.temp_c < 0 && m.cpu_percent >= 90)) return "feverish";
  if (m.disk_percent >= 85) return "hungry";
  if (m.zombies >= 5) return "haunted";
  if (m.cpu_percent >= 70 || m.load1 > (m.ncpu || 4)) return "tired";
  if (prediction && (prediction.mood || prediction.mood_hint) === "worried") return "worried";
  const sleepAfter = period === "night" ? NIGHT_SLEEP_AFTER_SEC : SLEEP_AFTER_SEC;
  if ((m.idle_seconds || 0) >= sleepAfter) return "sleeping";
  return "happy";
}

function drawSpark(rows) {
  const cv = document.getElementById("spark"), ctx = cv.getContext("2d");
  ctx.clearRect(0, 0, cv.width, cv.height);
  const last = rows.slice(-60);
  const draw = (key, color) => {
    ctx.beginPath(); ctx.strokeStyle = color; ctx.lineWidth = 2;
    last.forEach((r, i) => {
      const x = i * (cv.width / 59), y = cv.height - (num(r, key) / 100) * cv.height;
      i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
    });
    ctx.stroke();
  };
  draw("cpu_percent", "#0b6e5d"); draw("mem_percent", "#e07a1f");
}

function publishMood(mood) {
  fetch("mood", { method: "POST", body: mood }).catch(() => { });
}

async function fetchText(url) {
  const r = await fetch(url, { cache: "no-store" });
  if (!r.ok) throw new Error(url + " " + r.status);
  return await r.text();
}

async function tick() {
  let rows = [], alerts = "", prediction = null, guard = null;
  try { rows = parseCsv(await fetchText("data/history.csv")); } catch (e) { }
  try { alerts = await fetchText("data/alerts.log"); } catch (e) { }
  try { prediction = JSON.parse(await fetchText("data/prediction.json")); } catch (e) { }
  try { guard = JSON.parse(await fetchText("data/security.json")); } catch (e) { }
  if (!rows.length) return;

  const last = rows[rows.length - 1];
  const m = {
    cpu_percent: num(last, "cpu_percent"), mem_percent: num(last, "mem_percent"),
    disk_percent: num(last, "disk_percent"), temp_c: num(last, "temp_c"),
    load1: num(last, "load1"), zombies: num(last, "zombies"),
    ncpu: num(last, "ncpu") || navigator.hardwareConcurrency || 4,
    idle_seconds: last.idle_seconds !== undefined ? num(last, "idle_seconds") : idleSeconds(rows),
  };
  const guardAge = guard && guard.epoch ? Math.floor(Date.now() / 1000) - guard.epoch : null;
  const period = timeOfDay(new Date().getHours());
  document.body.className = "time-" + period;
  const autoMood = decideMood(m, guardAge, prediction, period);
  if (lastAutoMood && autoMood !== lastAutoMood) playMood(autoMood);
  lastAutoMood = autoMood;
  if (manualMood && Date.now() > manualUntil) manualMood = null;
  const mood = manualMood || autoMood;
  const activeButton = manualMood || "auto";
  document.querySelectorAll("#mood-buttons button").forEach(btn => {
    btn.classList.toggle("active", btn.dataset.mood === activeButton);
  });
  document.getElementById("override-status").textContent = manualMood
    ? `Manual demo override: ${FACES[mood].label} — auto resumes in ${Math.max(0, Math.ceil((manualUntil - Date.now()) / 1000))} s`
    : "Auto — mood from real metrics";

  document.getElementById("hostname").textContent = last.hostname + " · " + last.iso;
  document.getElementById("face").textContent = FACES[mood].face;
  document.getElementById("face").className = "face mood-" + mood;
  const badge = document.getElementById("mood-badge");
  badge.textContent = FACES[mood].label; badge.className = "badge mood-" + mood;
  document.getElementById("mood-sentence").textContent = FACES[mood].sentence;
  if (mood !== currentMood) { currentMood = mood; }
  publishMood(mood);

  const set = (id, v) => { document.getElementById(id).textContent = v; };
  set("m-cpu", m.cpu_percent.toFixed(0) + "%"); set("m-mem", m.mem_percent.toFixed(0) + "%");
  set("m-disk", m.disk_percent.toFixed(0) + "%"); set("m-load", m.load1.toFixed(2));
  set("m-temp", m.temp_c < 0 ? "no sensor" : m.temp_c.toFixed(0) + "°C");
  const has = key => last[key] !== undefined;
  set("m-down", has("net_down_kbps") ? num(last, "net_down_kbps").toFixed(0) + " KB/s" : "n/a");
  set("m-up", has("net_up_kbps") ? num(last, "net_up_kbps").toFixed(0) + " KB/s" : "n/a");
  set("m-zombies", has("zombies") ? String(m.zombies) : "n/a"); set("m-idle", m.idle_seconds.toFixed(0) + " s");
  document.getElementById("b-cpu").style.width = m.cpu_percent + "%";
  document.getElementById("b-mem").style.width = m.mem_percent + "%";
  document.getElementById("b-disk").style.width = m.disk_percent + "%";

  document.getElementById("sneeze").textContent =
    num(last, "net_down_kbps") >= SNEEZE_KBPS ? "achoo! So much data dust in the network!" : "";

  set("time-line", TIME_LINE[period]);

  const hint = prediction && (prediction.mood || prediction.mood_hint);
  set("prediction", hint ? `${hint.toUpperCase()} — ${prediction.reason}` : "waiting for the brain…");
  const lastAlerts = alerts.trim().split("\n").filter(Boolean).slice(-5).reverse();
  document.getElementById("alerts").innerHTML = lastAlerts.length
    ? lastAlerts.map(a => "<li>" + a.replace(/</g, "&lt;") + "</li>").join("") : "<li>none yet</li>";
  set("security", guard && guard.epoch
    ? `Guard dog last event: ${guard.iso} — ${guard.reason}` : "Guard dog: no event yet.");

  drawSpark(rows);
}

document.querySelectorAll("#mood-buttons button").forEach(btn => {
  btn.addEventListener("click", () => {
    if (btn.dataset.mood === "auto") { manualMood = null; }
    else {
      manualMood = btn.dataset.mood; manualUntil = Date.now() + 30000;
      const f = FACES[manualMood];
      const faceEl = document.getElementById("face");
      faceEl.textContent = f.face; faceEl.className = "face mood-" + manualMood;
      const badge = document.getElementById("mood-badge");
      badge.textContent = f.label; badge.className = "badge mood-" + manualMood;
      document.getElementById("mood-sentence").textContent = f.sentence;
      document.getElementById("override-status").textContent =
        `Manual demo override: ${f.label} — auto resumes in 30 s`;
      currentMood = manualMood; publishMood(manualMood); playMood(manualMood);
    }
    const activeMood = manualMood || "auto";
    document.querySelectorAll("#mood-buttons button").forEach(b =>
      b.classList.toggle("active", b.dataset.mood === activeMood));
    tick();
  });
});

const soundBtn = document.getElementById("sound-toggle");
if (soundBtn) soundBtn.addEventListener("click", () => {
  soundOn = !soundOn;
  if (!soundOn) stopSound();
  try { localStorage.setItem("syspet-sound", soundOn ? "on" : "off"); } catch (e) { }
  showSoundButton();
});
showSoundButton();

tick();
setInterval(tick, 2000);
