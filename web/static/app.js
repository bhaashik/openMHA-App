const frequencies = [250, 500, 1000, 2000, 4000, 8000];

const profileInput = document.querySelector("#profile");
const runtimeOutput = document.querySelector("#runtime-output");
const modeOutput = document.querySelector("#mode-output");
const audiogramOutput = document.querySelector("#audiogram-output");
const statusSummary = document.querySelector("#status-summary");
const statusDetail = document.querySelector("#status-detail");
const connectionDot = document.querySelector("#connection-dot");
const audiogramGrid = document.querySelector("#audiogram-grid");
const notes = document.querySelector("#notes");

function profile() {
  return profileInput.value.trim() || "raspberry-pi";
}

function show(target, payload) {
  target.textContent = typeof payload === "string" ? payload : JSON.stringify(payload, null, 2);
}

async function api(path, options = {}) {
  const response = await fetch(path, {
    headers: { "content-type": "application/json" },
    ...options,
  });
  const payload = await response.json();
  if (!response.ok) {
    throw new Error(payload.error || "request failed");
  }
  return payload;
}

async function refreshStatus() {
  try {
    const payload = await api(`/api/status?profile=${encodeURIComponent(profile())}`);
    const status = payload.status || {};
    const jack = status.jack || "unknown";
    const mha = status.mha || "unknown";
    connectionDot.className = payload.ok ? "dot ok" : "dot error";
    statusSummary.textContent = `JACK ${jack}; openMHA ${mha}`;
    statusDetail.textContent = `${status.profile || profile()} | ${status.backend || "backend unknown"}`;
    show(runtimeOutput, payload.raw.stdout || payload);
  } catch (error) {
    connectionDot.className = "dot error";
    statusSummary.textContent = "Status unavailable";
    statusDetail.textContent = error.message;
  }
}

async function postAction(action) {
  const payload = await api(`/api/${action}`, {
    method: "POST",
    body: JSON.stringify({ profile: profile() }),
  });
  show(runtimeOutput, payload);
  await refreshStatus();
}

async function setMode(mode) {
  const payload = await api("/api/mode", {
    method: "POST",
    body: JSON.stringify({ profile: profile(), mode }),
  });
  show(modeOutput, payload);
}

function renderAudiogram() {
  audiogramGrid.innerHTML = "";
  for (const freq of frequencies) {
    const freqLabel = document.createElement("div");
    freqLabel.className = "freq";
    freqLabel.textContent = `${freq} Hz`;
    audiogramGrid.appendChild(freqLabel);

    for (const ear of ["left", "right"]) {
      const input = document.createElement("input");
      input.type = "number";
      input.inputMode = "decimal";
      input.min = "-10";
      input.max = "120";
      input.step = "5";
      input.placeholder = "dB";
      input.dataset.ear = ear;
      input.dataset.freq = String(freq);
      audiogramGrid.appendChild(input);
    }
  }
}

function collectAudiogram() {
  const ears = { left: {}, right: {} };
  for (const input of audiogramGrid.querySelectorAll("input")) {
    ears[input.dataset.ear][input.dataset.freq] = input.value;
  }
  return { ears, notes: notes.value };
}

async function saveAudiogram() {
  const payload = await api("/api/audiogram", {
    method: "POST",
    body: JSON.stringify(collectAudiogram()),
  });
  show(audiogramOutput, payload);
}

async function loadAudiogram() {
  const payload = await api("/api/audiogram");
  const audiogram = payload.audiogram || {};
  const ears = audiogram.ears || {};
  for (const input of audiogramGrid.querySelectorAll("input")) {
    const value = ears[input.dataset.ear]?.[input.dataset.freq];
    input.value = value ?? "";
  }
  notes.value = audiogram.notes || "";
}

document.querySelectorAll("[data-action]").forEach((button) => {
  button.addEventListener("click", () => postAction(button.dataset.action).catch((error) => show(runtimeOutput, error.message)));
});

document.querySelectorAll("[data-mode]").forEach((button) => {
  button.addEventListener("click", () => setMode(button.dataset.mode).catch((error) => show(modeOutput, error.message)));
});

document.querySelector("#query-mode").addEventListener("click", async () => {
  try {
    const payload = await api(`/api/query?profile=${encodeURIComponent(profile())}&name=mode`);
    show(modeOutput, payload.raw.stdout || payload);
  } catch (error) {
    show(modeOutput, error.message);
  }
});

document.querySelector("#save-audiogram").addEventListener("click", () => saveAudiogram().catch((error) => show(audiogramOutput, error.message)));

renderAudiogram();
loadAudiogram().catch(() => {});
refreshStatus();
setInterval(refreshStatus, 6000);
