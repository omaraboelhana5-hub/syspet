"use strict";
/* SysPet face: polls the shared Docker volume files served under data/,
   decides the mood from the LAST history line + guard + brain files.
   Thresholds here must match DESIGN.md section B / collector/collect.sh.
   Face authors (README): A = happy+tired, B = hungry+feverish+sleeping,
   C = scared+worried+haunted. Replace names with your team. */

// ---- thresholds (TA live-change: sleep after N seconds = this one line) ----
const SLEEP_AFTER_SEC = 120;
const SNEEZE_KBPS = 1000; // bonus habit: sneeze when download is busy

// Bomboclat the teddy bear: round ears (o)(o), muzzle \_o_/.
// TODO team: each member re-draws/claims their faces (see README) in your own style.
const FACES = {
  happy:     { label: "Happy",     face: " (o)   (o)\n(=^_^=)\n  \\_o_/", sentence: "I feel great! Everything is balanced." },
  tired:     { label: "Tired",     face: " \\     /\n(=-_-=)~\n  -----", sentence: "so... much... running... my little paws are tired." },
  hungry:    { label: "Hungry",    face: " (o)   (o)\n(>o<)\n  \\_o_/", sentence: "My honey jar is almost empty... I mean my disk! Feed me space!" },
  feverish:  { label: "Feverish",  face: " ~ (o) (o) ~\n(=O_O=)!\n  \\_o_/", sentence: "I am burning up! Too hot, too hot!" },
  scared:    { label: "Scared",    face: "/// (o) (o) ///\n(=0_0=)?\n  \\_o_/", sentence: "Something strange happened. I am scared!" },
  worried:   { label: "Worried",   face: " (o)  /\n(=u_u)\n  \\_o/", sentence: "I feel trouble coming... the brain is worried." },
  sleeping:  { label: "Sleeping",  face: " (o)   (o)  zZ\n(=-_-=)\n  \\_o_/", sentence: "Zzz... the machine is quiet, Bomboclat sleeps." },
  haunted:   { label: "Haunted",   face: " . (o)   (o) .\n(=x_x=)\n  \\_o_/", sentence: "Ghost processes! Zombies are following me!" },
};
const BEEP = { happy: 660, tired: 220, hungry: 330, feverish: 880, scared: 990, worried: 440, sleeping: 180, haunted: 520 };

let currentMood = "";
let manualMood = null;    // demo buttons set this; null = Auto (real metrics)
let manualUntil = 0;      // manual override expires after 30 s
let audioCtx = null;
document.addEventListener("click", () => { // browsers only allow sound after a click
  try { audioCtx = audioCtx || new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { audioCtx = null; }
});
function beep(mood) {
  if (!audioCtx || !BEEP[mood]) return;
  const osc = audioCtx.createOscillator(), gain = audioCtx.createGain();
  osc.frequency.value = BEEP[mood]; gain.gain.value = 0.05;
  osc.connect(gain); gain.connect(audioCtx.destination);
  osc.start(); osc.stop(audioCtx.currentTime + 0.15);
}

// Parse our CSV (collector/collect.sh) into row objects keyed by the header.
function parseCsv(text) {
  const lines = text.trim().split("\n").filter(Boolean);
  if (lines.length < 2) return [];
  const head = lines[0].split(",");
  return lines.slice(1).map(line => {
    const parts = line.split(","), row = {};
    head.forEach((h, i) => { row[h] = parts[i]; });
    return row;
  });
}
const num = (row, key) => parseFloat(row[key] || "0") || 0;

// THE mood rules. Priority top-down when several fire at once.
function decideMood(m, guardAgeSec, prediction) {
  if (guardAgeSec !== null && guardAgeSec < 60) return "scared";                 // guard dog event
  if (m.temp_c >= 75 || (m.temp_c < 0 && m.cpu_percent >= 90)) return "feverish"; // sensor, or VM fallback
  if (m.disk_percent >= 85) return "hungry";
  if (m.zombies >= 5) return "haunted";                                          // extra metric (bonus mood)
  if (m.cpu_percent >= 70 || m.load1 > (m.ncpu || 4)) return "tired";
  if (prediction && prediction.mood_hint === "worried") return "worried";        // brain prediction
  if ((m.idle_seconds || 0) >= SLEEP_AFTER_SEC) return "sleeping";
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

async function fetchText(url) {
  const r = await fetch(url, { cache: "no-store" });
  if (!r.ok) throw new Error(url + " " + r.status);
  return await r.text();
}

async function tick() {
  let rows = [], alerts = "", prediction = null, guard = null;
  try { rows = parseCsv(await fetchText("data/history.csv")); } catch (e) { /* volume empty at first start */ }
  try { alerts = await fetchText("data/alerts.log"); } catch (e) { }
  try { prediction = JSON.parse(await fetchText("data/prediction.json")); } catch (e) { }
  try { guard = JSON.parse(await fetchText("data/security.json")); } catch (e) { }
  if (!rows.length) return;

  const last = rows[rows.length - 1];
  const m = {
    cpu_percent: num(last, "cpu_percent"), mem_percent: num(last, "mem_percent"),
    disk_percent: num(last, "disk_percent"), temp_c: num(last, "temp_c"),
    load1: num(last, "load1"), zombies: num(last, "zombies"), ncpu: num(last, "ncpu"),
    idle_seconds: num(last, "idle_seconds"),
  };
  const guardAge = guard && guard.epoch ? Math.floor(Date.now() / 1000) - guard.epoch : null;
  const autoMood = decideMood(m, guardAge, prediction);
  if (manualMood && Date.now() > manualUntil) manualMood = null; // 30 s demo timeout
  const mood = manualMood || autoMood;
  document.querySelectorAll("#mood-buttons button").forEach(btn => {
    btn.classList.toggle("active", (btn.dataset.mood === "auto" && !manualMood) || btn.dataset.mood === mood);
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
  if (mood !== currentMood) { beep(mood); currentMood = mood; }

  const set = (id, v) => { document.getElementById(id).textContent = v; };
  set("m-cpu", m.cpu_percent.toFixed(0) + "%"); set("m-mem", m.mem_percent.toFixed(0) + "%");
  set("m-disk", m.disk_percent.toFixed(0) + "%"); set("m-load", m.load1.toFixed(2));
  set("m-temp", m.temp_c < 0 ? "no sensor" : m.temp_c.toFixed(0) + "°C");
  set("m-down", num(last, "net_down_kbps").toFixed(0) + " KB/s");
  set("m-up", num(last, "net_up_kbps").toFixed(0) + " KB/s");
  set("m-zombies", String(m.zombies)); set("m-idle", m.idle_seconds.toFixed(0) + " s");
  document.getElementById("b-cpu").style.width = m.cpu_percent + "%";
  document.getElementById("b-mem").style.width = m.mem_percent + "%";
  document.getElementById("b-disk").style.width = m.disk_percent + "%";

  document.getElementById("sneeze").textContent =
    num(last, "net_down_kbps") >= SNEEZE_KBPS ? "achoo! So much data dust in the network!" : "";

  const hour = new Date().getHours();
  set("time-line", hour < 5 || hour >= 23 ? "It is night — Bomboclat curls up for a nap."
    : hour < 12 ? "Good morning!" : hour < 18 ? "A normal day on this machine." : "Good evening!");

  set("prediction", prediction ? `${prediction.mood_hint.toUpperCase()} — ${prediction.reason}` : "waiting for the brain…");
  const lastAlerts = alerts.trim().split("\n").filter(Boolean).slice(-5).reverse();
  document.getElementById("alerts").innerHTML = lastAlerts.length
    ? lastAlerts.map(a => "<li>" + a.replace(/</g, "&lt;") + "</li>").join("") : "<li>none yet</li>";
  set("security", guard && guard.epoch
    ? `Guard dog last event: ${guard.iso} — ${guard.reason}` : "Guard dog: no event yet.");

  drawSpark(rows);
}

// Demo buttons: force a mood for 30 s, or back to Auto. Real metrics still
// drive Auto mode (decideMood) — this panel is only for demos/photos.
document.querySelectorAll("#mood-buttons button").forEach(btn => {
  btn.addEventListener("click", () => {
    if (btn.dataset.mood === "auto") { manualMood = null; }
    else {
      manualMood = btn.dataset.mood; manualUntil = Date.now() + 30000;
      // render instantly; tick() below refreshes numbers and confirms it
      const f = FACES[manualMood];
      const faceEl = document.getElementById("face");
      faceEl.textContent = f.face; faceEl.className = "face mood-" + manualMood;
      const badge = document.getElementById("mood-badge");
      badge.textContent = f.label; badge.className = "badge mood-" + manualMood;
      document.getElementById("mood-sentence").textContent = f.sentence;
      document.getElementById("override-status").textContent =
        `Manual demo override: ${f.label} — auto resumes in 30 s`;
      currentMood = manualMood; beep(manualMood);
    }
    const activeMood = manualMood || "auto";
    document.querySelectorAll("#mood-buttons button").forEach(b =>
      b.classList.toggle("active", b.dataset.mood === activeMood));
    tick();
  });
});

tick();
setInterval(tick, 2000); // live numbers every 2 s
