function fmt(secs) {
  const m = Math.floor(secs / 60);
  const s = secs % 60;
  return `${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
}

async function refresh() {
  const res = await chrome.storage.local.get("bpState");
  const state = res.bpState;
  if (!state) return;

  const now = Date.now();
  for (const [key, elId] of [["instagram", "igStatus"], ["facebook", "fbStatus"]]) {
    const s = state[key];
    const el = document.getElementById(elId);
    if (s.blockedUntil > now) {
      const rem = Math.ceil((s.blockedUntil - now) / 1000);
      el.textContent = `Blocked (${fmt(rem)})`;
    } else {
      el.textContent = `${fmt(s.usedSeconds)} / 05:00`;
    }
  }
}

setInterval(refresh, 1000);
refresh();
