"use strict";
/* Hourly report: same history.csv as app.js, last 3600 s (fallback: last 720 rows).
   Summary stats + plain-canvas chart + 1-minute sample table. No libraries. */
async function load() {
  const text = await (await fetch("data/history.csv", { cache: "no-store" })).text();
  const lines = text.trim().split("\n").filter(Boolean);
  const head = lines[0].split(",");
  const rows = lines.slice(1).map(line => {
    const p = line.split(","), r = {};
    head.forEach((h, i) => { r[h] = p[i]; });
    return r;
  });
  const num = (r, k) => parseFloat(r[k] || "0") || 0;
  const now = Date.now() / 1000;
  let hour = rows.filter(r => num(r, "timestamp") >= now - 3600);
  if (hour.length < 10) hour = rows.slice(-720);

  const stats = key => {
    const v = hour.map(r => num(r, key));
    return { avg: v.reduce((a, b) => a + b, 0) / (v.length || 1), max: Math.max(...v, 0) };
  };
  const cpu = stats("cpu_percent"), mem = stats("mem_percent"), disk = stats("disk_percent");
  const set = (id, v) => { document.getElementById(id).textContent = v; };
  set("s-cpu-avg", cpu.avg.toFixed(1) + "%"); set("s-cpu-max", cpu.max.toFixed(0) + "%");
  set("s-mem-avg", mem.avg.toFixed(1) + "%"); set("s-mem-max", mem.max.toFixed(0) + "%");
  set("s-disk-avg", disk.avg.toFixed(1) + "%"); set("s-disk-max", disk.max.toFixed(0) + "%");
  set("s-count", String(hour.length));
  if (hour.length) set("range", `${hour[0].iso} → ${hour[hour.length - 1].iso} on ${hour[0].hostname}`);

  const cv = document.getElementById("chart"), ctx = cv.getContext("2d");
  ctx.clearRect(0, 0, cv.width, cv.height);
  const draw = (key, color) => {
    ctx.beginPath(); ctx.strokeStyle = color; ctx.lineWidth = 2;
    hour.forEach((r, i) => {
      const x = hour.length > 1 ? i * (cv.width / (hour.length - 1)) : 0;
      const y = cv.height - (num(r, key) / 100) * cv.height;
      i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
    });
    ctx.stroke();
  };
  draw("cpu_percent", "#0b6e5d"); draw("mem_percent", "#e07a1f");

  const step = 12; // every 12th sample ≈ 1 minute at INTERVAL=5
  let html = "<table><tr><th>time</th><th>CPU%</th><th>MEM%</th><th>DISK%</th><th>TEMP</th></tr>";
  for (let i = 0; i < hour.length; i += step) {
    const r = hour[i];
    html += `<tr><td>${r.iso}</td><td>${num(r, "cpu_percent").toFixed(0)}</td><td>${num(r, "mem_percent").toFixed(0)}</td><td>${num(r, "disk_percent").toFixed(0)}</td><td>${num(r, "temp_c") < 0 ? "–" : num(r, "temp_c") + "°C"}</td></tr>`;
  }
  document.getElementById("table-wrap").innerHTML = html + "</table>";
}
load().catch(e => { document.getElementById("range").textContent = "no history yet: " + e.message; });
