const LIMIT_SECONDS = 5 * 60; // 5 minutes
const COOLDOWN_MS = 15 * 60 * 1000; // 15 minutes

const DEFAULT_STATE = {
  instagram: { usedSeconds: 0, blockedUntil: 0 },
  facebook: { usedSeconds: 0, blockedUntil: 0 }
};

function getSiteFromUrl(url) {
  if (!url) return null;
  try {
    const host = new URL(url).hostname.toLowerCase();
    if (host.includes("instagram.com")) return "instagram";
    if (host.includes("facebook.com")) return "facebook";
  } catch (_) {}
  return null;
}

async function getState() {
  const res = await chrome.storage.local.get("bpState");
  return res.bpState || structuredClone(DEFAULT_STATE);
}

async function saveState(state) {
  await chrome.storage.local.set({ bpState: state });
}

async function redirectIfBlocked(tabId, site) {
  const url = chrome.runtime.getURL(`blocked.html?site=${site}`);
  try {
    await chrome.tabs.update(tabId, { url });
  } catch (_) {}
}

chrome.runtime.onInstalled.addListener(async () => {
  await saveState(structuredClone(DEFAULT_STATE));
  chrome.alarms.create("bpTick", { periodInMinutes: 1 / 60 }); // fallback
});

// 1-second ticker while service worker is active + alarm backup
setInterval(async () => {
  const [activeTab] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
  if (!activeTab || !activeTab.url) return;

  const site = getSiteFromUrl(activeTab.url);
  if (!site) return;

  const state = await getState();
  const now = Date.now();
  const siteState = state[site];

  // Auto-unlock if 15-minute cooldown finished
  if (siteState.blockedUntil > 0 && now >= siteState.blockedUntil) {
    siteState.blockedUntil = 0;
    siteState.usedSeconds = 0;
    await saveState(state);
    return;
  }

  // Already blocked -> redirect
  if (siteState.blockedUntil > now) {
    await redirectIfBlocked(activeTab.id, site);
    return;
  }

  // Count 1 second of active usage
  siteState.usedSeconds += 1;
  if (siteState.usedSeconds >= LIMIT_SECONDS) {
    siteState.blockedUntil = now + COOLDOWN_MS;
    await saveState(state);
    await redirectIfBlocked(activeTab.id, site);
  } else {
    await saveState(state);
  }
}, 1000);

chrome.tabs.onUpdated.addListener(async (tabId, changeInfo, tab) => {
  const url = changeInfo.url || tab.url;
  const site = getSiteFromUrl(url);
  if (!site) return;

  const state = await getState();
  const now = Date.now();
  if (state[site].blockedUntil > now) {
    await redirectIfBlocked(tabId, site);
  }
});
