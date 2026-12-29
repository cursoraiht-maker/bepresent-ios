const params = new URLSearchParams(window.location.search);
const site = params.get("site") || "instagram";
const label = site.charAt(0).toUpperCase() + site.slice(1);

document.getElementById("msg").textContent =
  `You reached your 5-minute limit for ${label}. Take a deep breath and stay present.`;

async function updateCountdown() {
  const res = await chrome.storage.local.get("bpState");
  const state = res.bpState;
  if (!state || !state[site]) return;

  const remainingMs = Math.max(0, state[site].blockedUntil - Date.now());
  const totalSecs = Math.ceil(remainingMs / 1000);
  const mins = Math.floor(totalSecs / 60);
  const secs = totalSecs % 60;
  document.getElementById("countdown").textContent =
    `${String(mins).padStart(2, "0")}:${String(secs).padStart(2, "0")}`;

  if (remainingMs === 0) {
    window.location.href = `https://www.${site}.com`;
  }
}

document.getElementById("unlockBtn").addEventListener("click", async () => {
  const res = await chrome.storage.local.get("bpState");
  const state = res.bpState || {};
  state[site] = { usedSeconds: 0, blockedUntil: 0 };
  await chrome.storage.local.set({ bpState: state });
  window.location.href = `https://www.${site}.com`;
});

setInterval(updateCountdown, 1000);
updateCountdown();
