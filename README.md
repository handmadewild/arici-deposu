[ai_studio_code (2).html](https://github.com/user-attachments/files/36554241/ai_studio_code.2.html)
<!doctype html>
<html lang="tr">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0" />
  <title>YAZ KIZIM — Çevrimdışı Arıcılık Asistanı</title>
  <style>
    :root {
      --bg: #F8F7F4; --card: #FFFFFF; --ink: #0F172A; --muted: #475569;
      --amber: #B45309; --green: #15803D; --red: #B91C1C; --blue: #1D4ED8;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0; font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
      background: var(--bg); color: var(--ink); padding-bottom: 112px;
    }
    header {
      position: sticky; top: 0; z-index: 30; background: #FFFFFF;
      border-bottom: 3px solid var(--ink); padding: 10px 12px;
      display: flex; align-items: center; justify-content: space-between; gap: 8px; flex-wrap: wrap;
    }
    .brand { font-size: 19px; font-weight: 900; letter-spacing: -0.02em; }
    .nav-tabs { display: flex; gap: 6px; flex-wrap: wrap; }
    .btn {
      min-height: 54px; padding: 10px 14px; border: 2px solid var(--ink); border-radius: 12px;
      background: #FFFFFF; color: var(--ink); font-weight: 800; font-size: 13px;
      cursor: pointer; display: inline-flex; align-items: center; justify-content: center; gap: 6px;
    }
    .btn:active { transform: scale(0.98); }
    .btn-dark { background: var(--ink); color: #FFFFFF; }
    .btn-amber { background: var(--amber); border-color: var(--amber); color: #FFFFFF; }
    .btn-green { background: var(--green); border-color: var(--green); color: #FFFFFF; }
    .btn-red { background: var(--red); border-color: var(--red); color: #FFFFFF; }
    .btn-blue { background: var(--blue); border-color: var(--blue); color: #FFFFFF; }
    .btn-sm { min-height: 44px; padding: 8px 11px; font-size: 12px; }
    main { max-width: 1280px; margin: 0 auto; padding: 12px; display: grid; gap: 12px; }
    .card { background: var(--card); border: 2px solid var(--ink); border-radius: 16px; padding: 14px; }
    .grid-4 { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; }
    .grid-2 { display: grid; grid-template-columns: repeat(2, 1fr); gap: 10px; }
    .grid-main { display: grid; grid-template-columns: 380px 1fr; gap: 14px; align-items: start; }
    @media (max-width: 900px) { .grid-4 { grid-template-columns: repeat(2, 1fr); } .grid-main { grid-template-columns: 1fr; } }
    @media (max-width: 520px) { .grid-2 { grid-template-columns: 1fr; } }
    .stat-box { background: var(--bg); border: 2px solid #CBD5E1; border-radius: 12px; padding: 10px 12px; }
    .stat-label { font-size: 11px; font-weight: 800; color: var(--muted); text-transform: uppercase; }
    .stat-val { font-size: 22px; font-weight: 900; font-family: ui-monospace, monospace; margin-top: 2px; }
    .stat-sub { font-size: 11px; font-weight: 700; color: var(--muted); margin-top: 2px; }
    .danger-box { background: #FEF2F2; border-color: #DC2626; color: #991B1B; }
    .warn-box { background: #FFFBEB; border-color: #D97706; color: #92400E; }
    .ok-box { background: #F0FDF4; border-color: #16A34A; color: #166534; }
    .blue-box { background: #EFF6FF; border-color: #1D4ED8; color: #1E3A8A; }
    .badge { display: inline-flex; align-items: center; gap: 4px; padding: 2px 8px; border-radius: 999px; font-size: 11px; font-weight: 800; border: 1.5px solid; }
    .badge-ok { background: #DCFCE7; border-color: #16A34A; color: #166534; }
    .badge-warn { background: #FEF3C7; border-color: #D97706; color: #92400E; }
    .badge-alert { background: #FEE2E2; border-color: #DC2626; color: #991B1B; }
    .dot { width: 12px; height: 12px; border-radius: 50%; border: 2px solid #475569; display: inline-block; flex-shrink: 0; }
    input, select, textarea {
      width: 100%; min-height: 48px; padding: 10px 12px; border: 2px solid #94A3B8; border-radius: 12px;
      background: #F8F7F4; color: var(--ink); font-size: 14px; font-weight: 600; font-family: inherit;
    }
    input:focus, select:focus, textarea:focus { outline: none; border-color: var(--ink); background: #FFFFFF; }
    .hive-item {
      width: 100%; text-align: left; padding: 12px; border: 2px solid #CBD5E1; border-radius: 12px;
      background: #F8F7F4; cursor: pointer; display: block; margin-bottom: 8px;
    }
    .hive-item.active { background: #FFFBEB; border-color: var(--ink); }
    .voice-bar {
      position: fixed; left: 0; right: 0; bottom: 0; z-index: 50;
      padding: 10px 12px; background: rgba(248, 247, 244, 0.97); border-top: 2px solid var(--ink);
    }
    .voice-inner { max-width: 900px; margin: 0 auto; display: flex; gap: 8px; align-items: stretch; }
    .voice-btn {
      flex: 1; min-height: 60px; border-radius: 14px; border: 3px solid #F59E0B;
      background: var(--ink); color: #FFFFFF; font-size: 14px; font-weight: 900;
      cursor: pointer; display: flex; align-items: center; justify-content: center; gap: 8px;
    }
    .voice-btn.listening { background: var(--red); border-color: #FFFFFF; }
    .toast {
      max-width: 900px; margin: 0 auto 8px; padding: 10px 14px;
      background: var(--ink); color: #FFFFFF; border: 2px solid #22C55E;
      border-radius: 12px; font-size: 13px; font-weight: 700;
    }
    .row { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
    .between { justify-content: space-between; }
    .mt-2 { margin-top: 8px; } .mt-3 { margin-top: 12px; }
    .hist-item { padding: 10px 0; border-bottom: 1px solid #CBD5E1; }
    .hist-item:last-child { border-bottom: 0; }
    table { width: 100%; border-collapse: collapse; font-size: 12px; }
    th, td { padding: 8px 6px; border-bottom: 1px solid #E2E8F0; text-align: left; }
    th { font-weight: 800; color: var(--muted); }
    .cam-box {
      position: relative; background: #0F172A; border-radius: 14px; overflow: hidden;
      min-height: 220px; display: flex; align-items: center; justify-content: center;
      border: 2px solid var(--ink);
    }
    video { width: 100%; max-height: 340px; object-fit: cover; display: block; }
    .cam-guide {
      position: absolute; width: 220px; height: 110px; border: 3px solid #FBBF24;
      border-radius: 12px; pointer-events: none; box-shadow: 0 0 0 9999px rgba(0,0,0,0.28);
    }
  </style>
</head>
<body>

<header>
  <div class="brand">🐝 YAZ KIZIM</div>
  <div class="nav-tabs">
    <button class="btn btn-sm" id="tab-hives" onclick="setTab('hives')">Kovanlar</button>
    <button class="btn btn-sm" id="tab-camera" onclick="setTab('camera')">📷 Plaka Tara</button>
    <button class="btn btn-sm" id="tab-finance" onclick="setTab('finance')">Gelir-Gider</button>
    <button class="btn btn-sm" id="tab-backup" onclick="setTab('backup')">Yedek</button>
  </div>
</header>

<main id="app-root"></main>

<div class="voice-bar">
  <div id="voice-toast" class="toast" style="display:none;"></div>
  <div id="manual-cmd-box" style="max-width:900px;margin:0 auto 8px;display:none;gap:8px;">
    <input id="manual-cmd-input" placeholder="Örn: 12 numaralı kovana kek verildi, durumu güçlü" />
    <button class="btn btn-dark" onclick="submitManualCmd()">Kaydet</button>
  </div>
  <div class="voice-inner">
    <button id="mic-btn" class="voice-btn" onclick="toggleVoice()">🎤 MİKROFONA BAS VE KONUŞ (YAZ KIZIM)</button>
    <button class="btn" style="min-width:60px;" title="Yazıyla Gir" onclick="toggleManualBox()">⌨️</button>
  </div>
</div>

<script>
(function() {
  const K_HIVES = "yazkizim_hives_v1";
  const K_APIARIES = "yazkizim_apiaries_v1";
  const K_FINANCE = "yazkizim_finance_v1";
  const K_LOGS = "yazkizim_general_logs_v1";
  const K_APIKEY = "yazkizim_gemini_key_v1";

  const daysAgo = (d) => new Date(Date.now() - d * 86400000).toISOString().split("T")[0];
  const DEFAULT_APIARIES = ["Reşadiye Bal Ormanı", "Beykoz", "Paşaköy"];
  const SEED_HIVES = [
    {
      id: "hive-k012", plateCode: "K-012", customName: "Kaan", isActive: true,
      apiaryLocation: "Reşadiye Bal Ormanı", beeRace: "Kafkas Melezi",
      queenYear: "2025", queenBreeder: "Ana Arı Gen Avrasya", isTrustedBreeder: true, isQueenless: false,
      originType: "Bölme", originNote: "Eski 2 nolu kovandan bölündü",
      colonyStrength: "Güçlü · 8 çerçeve", status: "normal", feedingStatus: "Kek Verildi", lastFeedingDate: daysAgo(4),
      hardware: { pollenTrapBottom: "Var - Kapalı", doublePollenGrid: "Kapalı", coverType: "Strafor", winterClusterLock: true },
      varroaTreatment: { treatmentName: "Oksalik Asit Damlatma", firstCureDate: daysAgo(6), intervalDays: 7, secondCureDate: "" },
      history: [
        { id: "h1", createdAt: new Date(Date.now() - 4*86400000).toISOString(), category: "Besleme", title: "Kış keki ve salkım", summary: "1 kg kek verildi, kış salkımı sıkı.", feedingAmount: 1, harvestKg: 0 },
        { id: "h2", createdAt: new Date(Date.now() - 18*86400000).toISOString(), category: "Hasat", title: "Kestane balı hasadı", summary: "14.5 kg bal alındı.", feedingAmount: 0, harvestKg: 14.5 }
      ]
    },
    {
      id: "hive-k027", plateCode: "K-027", customName: "Zümrüt", isActive: true,
      apiaryLocation: "Beykoz", beeRace: "Anadolu Arısı",
      queenYear: "2024", queenBreeder: "Naturel Arıcılık", isTrustedBreeder: true, isQueenless: false,
      originType: "Birleştirme", originNote: "Eski 3 ve 4 birleştirildi",
      colonyStrength: "Orta · 6 çerçeve", status: "attention", feedingStatus: "Kek Verildi", lastFeedingDate: daysAgo(5),
      hardware: { pollenTrapBottom: "Var - Açık", doublePollenGrid: "Açık", coverType: "Bez", winterClusterLock: false },
      varroaTreatment: { treatmentName: "Oksalik Asit Damlatma", firstCureDate: daysAgo(7), intervalDays: 7, secondCureDate: "" },
      history: [
        { id: "h3", createdAt: new Date(Date.now() - 5*86400000).toISOString(), category: "Hastalık", title: "Varroa takibi", summary: "1. kür sonrası 2. kür günü geldi.", feedingAmount: 0, harvestKg: 0 }
      ]
    },
    {
      id: "hive-k042", plateCode: "K-042", customName: "Paşa", isActive: true,
      apiaryLocation: "Paşaköy", beeRace: "Karniyol",
      queenYear: "2023", queenBreeder: "Kendi Üretimimiz", isTrustedBreeder: false, isQueenless: true,
      originType: "Oğul", originNote: "Paşaköy doğal oğul",
      colonyStrength: "Zayıf · 4 çerçeve", status: "alert", feedingStatus: "Yok", lastFeedingDate: "",
      hardware: { pollenTrapBottom: "Standart Altlık", doublePollenGrid: "Yok", coverType: "Naylon Çuval", winterClusterLock: false },
      varroaTreatment: { treatmentName: "Oksalik Asit Damlatma", firstCureDate: "", intervalDays: 7, secondCureDate: "" },
      history: [
        { id: "h4", createdAt: new Date(Date.now() - 1*86400000).toISOString(), category: "Ana Arı", title: "Ana arısızlık uyarısı", summary: "Günlük yumurta görülmedi, acil kontrol.", feedingAmount: 0, harvestKg: 0 }
      ]
    }
  ];

  const SEED_FINANCE = [
    { id: "f1", date: daysAgo(18), type: "income", category: "Bal Satışı", amountTl: 11600, hivePlate: "K-012", note: "14.5 kg kestane balı satışı" },
    { id: "f2", date: daysAgo(10), type: "expense", category: "Kek / Şurup Besleme", amountTl: 2450, hivePlate: "", note: "Kışlık fondan arı keki" }
  ];

  function loadJson(key, fallback) {
    try {
      const r = localStorage.getItem(key);
      if (!r) { localStorage.setItem(key, JSON.stringify(fallback)); return JSON.parse(JSON.stringify(fallback)); }
      return JSON.parse(r);
    } catch { return JSON.parse(JSON.stringify(fallback)); }
  }

  let state = {
    tab: "hives",
    apiaries: loadJson(K_APIARIES, DEFAULT_APIARIES),
    hives: loadJson(K_HIVES, SEED_HIVES),
    finance: loadJson(K_FINANCE, SEED_FINANCE),
    logs: loadJson(K_LOGS, []),
    geminiKey: localStorage.getItem(K_APIKEY) || "",
    selectedApiary: "Tümü",
    onlyRisky: false,
    search: "",
    selectedHiveId: null,
    showNewHive: false,
    showNewApiary: false,
    showBulk: false,
    editingHive: false,
    showVarroaCalc: false,
    isListening: false,
    hiveVoiceListening: false,
    camStream: null,
    camPhotoDataUrl: "",
    camDetectedPlate: "",
    camStatusMsg: ""
  };
  state.selectedHiveId = state.hives[0]?.id || null;

  function saveAll() {
    try {
      localStorage.setItem(K_APIARIES, JSON.stringify(state.apiaries));
      localStorage.setItem(K_HIVES, JSON.stringify(state.hives));
      localStorage.setItem(K_FINANCE, JSON.stringify(state.finance));
      localStorage.setItem(K_LOGS, JSON.stringify(state.logs));
    } catch {
      showToast("Hafıza doldu! Eski fotoğraflı kayıtlardan bazılarını silin veya JSON yedek indirin.");
    }
  }

  function esc(s) {
    return String(s ?? "").replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");
  }

  function compressDataUrl(rawUrl, maxW = 720, quality = 0.62) {
    return new Promise((resolve) => {
      const img = new Image();
      img.onload = () => {
        const scale = img.width > maxW ? maxW / img.width : 1;
        const w = Math.max(1, Math.round(img.width * scale));
        const h = Math.max(1, Math.round(img.height * scale));
        const c = document.createElement("canvas");
        c.width = w; c.height = h;
        const ctx = c.getContext("2d");
        if (!ctx) { resolve(rawUrl); return; }
        ctx.drawImage(img, 0, 0, w, h);
        resolve(c.toDataURL("image/jpeg", quality));
      };
      img.onerror = () => resolve(rawUrl);
      img.src = rawUrl;
    });
  }

  function queenColor(yStr) {
    const y = parseInt(yStr, 10);
    if (isNaN(y)) return { label: "İşaretsiz", hex: "#E2E8F0" };
    const m = Math.abs(y) % 5;
    if (m === 1) return { label: "Beyaz (" + y + ")", hex: "#FFFFFF" };
    if (m === 2) return { label: "Sarı (" + y + ")", hex: "#FACC15" };
    if (m === 3) return { label: "Kırmızı (" + y + ")", hex: "#EF4444" };
    if (m === 4) return { label: "Yeşil (" + y + ")", hex: "#22C55E" };
    return { label: "Mavi (" + y + ")", hex: "#3B82F6" };
  }

  function cureInfo(t) {
    if (!t || !t.firstCureDate) return { st: "none", text: "Kür planlanmadı" };
    if (t.secondCureDate) return { st: "done", text: "2. Kür tamam (" + t.secondCureDate + ")" };
    const intv = parseInt(t.intervalDays || 7, 10);
    const targetMs = Date.parse(t.firstCureDate + "T00:00:00") + intv * 86400000;
    const target = new Date(targetMs).toISOString().split("T")[0];
    const todayMs = Date.parse(new Date().toISOString().split("T")[0] + "T00:00:00");
    const diff = Math.round((targetMs - todayMs) / 86400000);
    if (diff < 0) return { st: "due", text: "2. Kür " + Math.abs(diff) + " gün GECİKTİ!" };
    if (diff === 0) return { st: "due", text: "BUGÜN 2. KÜR GÜNÜ!" };
    if (diff <= 2) return { st: "soon", text: "2. Küre " + diff + " gün kaldı" };
    return { st: "ok", text: "2. Kür: " + target + " (" + diff + " gün)" };
  }

  function healthScore(h) {
    if (!h.isActive) return 0;
    let sc = 92;
    if (h.isQueenless) sc -= 35;
    if (h.status === "alert") sc -= 24;
    else if (h.status === "attention") sc -= 12;
    const age = new Date().getFullYear() - parseInt(h.queenYear || "2026", 10);
    if (age >= 3) sc -= 10;
    if ((h.colonyStrength || "").toLowerCase().includes("zayıf")) sc -= 15;
    if ((h.colonyStrength || "").toLowerCase().includes("güçlü")) sc += 4;
    if (cureInfo(h.varroaTreatment).st === "due") sc -= 12;
    return Math.max(5, Math.min(100, sc));
  }

  function showToast(msg, keepOpen) {
    const el = document.getElementById("voice-toast");
    el.textContent = msg;
    el.style.display = "block";
    clearTimeout(window._toastTimer);
    if (!keepOpen) {
      window._toastTimer = setTimeout(() => { el.style.display = "none"; }, 5000);
    }
  }

  function findHive(code) {
    const norm = (x) => String(x || "").toUpperCase().replace(/[^A-Z0-9]/g, "").replace(/^0+(?=\d)/, "");
    const digits = (x) => norm(x).replace(/^[A-Z]+/, "").replace(/^0+/, "");
    const ns = norm(code), ds = digits(code);
    return state.hives.find(h => norm(h.plateCode) === ns || (ds && digits(h.plateCode) === ds));
  }

  function applyTextToHive(hive, raw, photoUrl) {
    const text = raw.trim();
    const lower = text.toLocaleLowerCase("tr-TR");
    const today = new Date().toISOString().split("T")[0];
    let cat = "Genel Not";
    if (/kek|fondan/.test(lower) && /şurup|şerbet/.test(lower)) { hive.feedingStatus = "Kek + Şurup"; hive.lastFeedingDate = today; cat = "Besleme"; }
    else if (/kek|fondan/.test(lower)) { hive.feedingStatus = "Kek Verildi"; hive.lastFeedingDate = today; cat = "Besleme"; }
    else if (/şurup|şerbet/.test(lower)) { hive.feedingStatus = "Şurup Verildi"; hive.lastFeedingDate = today; cat = "Besleme"; }

    if (/güçlü/.test(lower)) { hive.colonyStrength = "Güçlü"; hive.status = "normal"; }
    else if (/zayıf/.test(lower)) { hive.colonyStrength = "Zayıf"; hive.status = "attention"; }
    if (/ana\s*arısız|anasız|ana\s*yok/.test(lower)) { hive.isQueenless = true; hive.status = "alert"; cat = "Ana Arı"; }
    if (/ana\s*arı\s*görüldü|ana\s*var/.test(lower)) { hive.isQueenless = false; hive.status = "normal"; cat = "Ana Arı"; }
    if (/salkım/.test(lower)) { hive.hardware.winterClusterLock = true; }
    if (/2\.?\s*kür/.test(lower)) { hive.varroaTreatment.secondCureDate = today; cat = "Tedavi"; }
    else if (/1\.?\s*kür|oksalik/.test(lower)) { hive.varroaTreatment.firstCureDate = today; hive.varroaTreatment.secondCureDate = ""; cat = "Tedavi"; }

    hive.history.unshift({
      id: "h-" + Date.now(), createdAt: new Date().toISOString(),
      category: cat, title: "🎤 Sesli Kayıt (" + cat + ")", summary: text,
      photoDataUrl: photoUrl || "", feedingAmount: 0, harvestKg: 0
    });
  }

  function makeHiveObj(plateCode, apiary, customName, extra) {
    return {
      id: "hive-" + Date.now(),
      plateCode: plateCode.toUpperCase(),
      customName: customName || "",
      isActive: true,
      apiaryLocation: apiary || state.apiaries[0],
      beeRace: (extra && extra.beeRace) || "Kafkas Melezi",
      queenYear: (extra && extra.queenYear) || String(new Date().getFullYear()),
      queenBreeder: (extra && extra.queenBreeder) || "Belirtilmedi",
      isTrustedBreeder: false, isQueenless: false,
      originType: (extra && extra.originType) || "Satın Alındı",
      originNote: (extra && extra.originNote) || "Yeni kayıt",
      colonyStrength: "Orta", status: "normal", feedingStatus: "Yok", lastFeedingDate: "",
      hardware: { pollenTrapBottom: "Standart Altlık", doublePollenGrid: "Yok", coverType: "Naylon Çuval", winterClusterLock: false },
      varroaTreatment: { treatmentName: "Oksalik Asit", firstCureDate: "", intervalDays: 7, secondCureDate: "" },
      history: [{ id: "h-" + Date.now(), createdAt: new Date().toISOString(), category: "Genel Not", title: "Kovan oluşturuldu", summary: plateCode.toUpperCase() + " eklendi.", photoDataUrl: (extra && extra.photoDataUrl) || "", feedingAmount: 0, harvestKg: 0 }]
    };
  }

  function parseAndApplyCommand(raw, forcedHiveId) {
    const text = raw.trim();
    if (!text) return;

    if (forcedHiveId) {
      const target = state.hives.find(h => h.id === forcedHiveId);
      if (target) {
        applyTextToHive(target, text);
        saveAll(); render();
        showToast(target.plateCode + " kovanına sesli not yazıldı: " + text);
        return;
      }
    }

    const lower = text.toLocaleLowerCase("tr-TR");
    const mExp = text.match(/\b([A-ZÇĞİÖŞÜ]{1,3}[- ]?\d{1,4})\b/i);
    const mNum = lower.match(/(?:\b(\d{1,4})\s*(?:numaralı|nolu|no'lu|numara)|\bkovan\s*(\d{1,4})\b|^(\d{1,4})\b)/i);
    const plateRaw = mExp ? mExp[1] : (mNum ? (mNum[1] || mNum[2] || mNum[3]) : null);

    if (!plateRaw) {
      state.logs.unshift({
        id: "g-" + Date.now(),
        createdAt: new Date().toISOString(),
        apiaryLocation: state.selectedApiary === "Tümü" ? state.apiaries[0] : state.selectedApiary,
        text
      });
      saveAll(); render();
      showToast("Genel Arılık Günlüğüne eklendi: " + text);
      return;
    }

    let hive = findHive(plateRaw);
    if (!hive) {
      const numOnly = plateRaw.replace(/\D/g, "");
      const code = numOnly ? "K-" + numOnly.padStart(3, "0") : plateRaw.toUpperCase();
      hive = makeHiveObj(code, state.selectedApiary === "Tümü" ? state.apiaries[0] : state.selectedApiary);
      state.hives.unshift(hive);
    }

    applyTextToHive(hive, text);
    state.selectedHiveId = hive.id;
    state.tab = "hives";
    saveAll(); render();
    showToast(hive.plateCode + " güncellendi: " + text);
  }

  // KAMERA / PLAKA TARAMA
  window.stopCam = function() {
    if (state.camStream) {
      state.camStream.getTracks().forEach(t => t.stop());
      state.camStream = null;
    }
  };

  window.startCam = async function() {
    stopCam();
    state.camStatusMsg = "Kamera başlatılıyor...";
    render();

    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      state.camStatusMsg = "Tarayıcı canlı kamerayı kapattı (dosya modu). Hemen aşağıdaki 'Kamerayla Fotoğraf Çek' butonunu kullanın!";
      render(); return;
    }

    try {
      let stream;
      try {
        stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: { ideal: "environment" } }, audio: false });
      } catch {
        stream = await navigator.mediaDevices.getUserMedia({ video: true, audio: false });
      }
      state.camStream = stream;
      state.camStatusMsg = "Kamera açık! Plakayı çerçeveye getirip 'Kareyi Çek'e basın.";
      render();
      const v = document.getElementById("cam-video");
      if (v) { v.srcObject = stream; v.play().catch(() => {}); }
    } catch (err) {
      const name = err && err.name ? err.name : "";
      if (!window.isSecureContext) {
        state.camStatusMsg = "Güvenlik nedeniyle canlı kamera sadece https:// adresinde açılır. Fotoğraf çekmek için aşağıdaki '📷 Kamerayla Fotoğraf Çek' butonunu kullanın.";
      } else if (name === "NotFoundError" || name === "DevicesNotFoundError") {
        state.camStatusMsg = "Cihazda / BlueStacks'te bağlı kamera bulunamadı. '🖼️ Galeriden Fotoğraf Seç' ile fotoğraf yükleyebilirsiniz.";
      } else {
        state.camStatusMsg = "Kamera izni verilmedi. Tarayıcı/BlueStacks ayarlarından kamera iznini açın veya aşağıdan 'Kamerayla Fotoğraf Çek' butonunu kullanın.";
      }
      render();
    }
  };

  async function processScannedImage(rawDataUrl) {
    const dataUrl = await compressDataUrl(rawDataUrl);
    state.camPhotoDataUrl = dataUrl;
    state.camStatusMsg = "Fotoğraf alındı, plaka kontrol ediliyor...";
    render();

    if ("BarcodeDetector" in window) {
      try {
        const img = new Image();
        img.src = dataUrl;
        await new Promise(res => { img.onload = res; img.onerror = res; });
        const det = new window.BarcodeDetector({ formats: ["qr_code", "code_128", "code_39", "ean_13"] });
        const codes = await det.detect(img);
        if (codes && codes.length > 0 && codes[0].rawValue) {
          state.camDetectedPlate = codes[0].rawValue.trim().toUpperCase();
          state.camStatusMsg = "Barkod/QR okundu: " + state.camDetectedPlate;
          render(); return;
        }
      } catch {}
    }

    if (state.geminiKey && navigator.onLine) {
      try {
        const b64 = dataUrl.split(",")[1];
        const res = await fetch("https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=" + encodeURIComponent(state.geminiKey), {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            contents: [{ parts: [
              { inline_data: { mime_type: "image/jpeg", data: b64 } },
              { text: "Bu fotoğraftaki arı kovanı plakasını veya numarasını (ör. K-012, 12, A5) sadece plaka kodu olarak yaz. Okunamıyorsa YOK yaz." }
            ]}]
          })
        });
        const j = await res.json();
        const txt = (j?.candidates?.[0]?.content?.parts?.[0]?.text || "").trim().toUpperCase();
        if (txt && txt !== "YOK") {
          state.camDetectedPlate = txt.split(/\s+/)[0];
          state.camStatusMsg = "Yapay zekâ plakayı okudu: " + state.camDetectedPlate;
          render(); return;
        }
      } catch {}
    }

    state.camStatusMsg = "Fotoğraf hazır! Aşağıdaki tuşlardan plaka numarasını seçin veya hızlıca kovan kartına basın.";
    render();
  }

  window.captureCamFrame = function() {
    const v = document.getElementById("cam-video");
    if (!v || v.readyState < 2) { showToast("Canlı kamera açık değil; 'Kamerayla Fotoğraf Çek' butonunu kullanın."); return; }
    const c = document.createElement("canvas");
    c.width = v.videoWidth || 800; c.height = v.videoHeight || 600;
    c.getContext("2d").drawImage(v, 0, 0, c.width, c.height);
    processScannedImage(c.toDataURL("image/jpeg", 0.8));
  };

  window.onCamFilePick = function(inp) {
    const f = inp.files[0]; if (!f) return;
    const r = new FileReader();
    r.onload = () => processScannedImage(String(r.result || ""));
    r.readAsDataURL(f);
    inp.value = "";
  };

  window.camAppendDigit = function(d) {
    const el = document.getElementById("cam-plate-input");
    if (!el) return;
    if (d === "CLR") el.value = "";
    else el.value = (el.value + d).toUpperCase();
    state.camDetectedPlate = el.value;
  };

  window.camPickQuickPlate = function(code) {
    state.camDetectedPlate = code;
    const el = document.getElementById("cam-plate-input");
    if (el) el.value = code;
  };

  window.openOrCreateFromCam = function(e) {
    e.preventDefault();
    const raw = (document.getElementById("cam-plate-input").value || "").trim().toUpperCase();
    if (!raw) { showToast("Lütfen plaka numarası girin veya mevcut kovana dokunun."); return; }
    let hive = findHive(raw);
    if (hive) {
      if (state.camPhotoDataUrl) {
        hive.history.unshift({
          id: "h-" + Date.now(), createdAt: new Date().toISOString(),
          category: "Kontrol", title: "📷 Kamera Taraması / Fotoğraf",
          summary: hive.plateCode + " kamera ile taranıp görüntülendi.",
          photoDataUrl: state.camPhotoDataUrl, feedingAmount: 0, harvestKg: 0
        });
      }
      state.selectedHiveId = hive.id;
      stopCam();
      state.tab = "hives";
      saveAll(); render();
      showToast(hive.plateCode + " açıldı!");
    } else {
      const code = /^\d+$/.test(raw) ? "K-" + raw.padStart(3, "0") : raw;
      hive = makeHiveObj(code, state.selectedApiary === "Tümü" ? state.apiaries[0] : state.selectedApiary, "", { photoDataUrl: state.camPhotoDataUrl });
      state.hives.unshift(hive);
      state.selectedHiveId = hive.id;
      stopCam();
      state.tab = "hives";
      saveAll(); render();
      showToast(code + " yeni kovan olarak eklendi!");
    }
  };

  // SES TANIMA (CANLI ÖNİZLEMELİ)
  function startRecognition(onFinal, onLive, onStateChange, onFallback) {
    const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SR) {
      onFallback();
      return null;
    }
    try {
      const rec = new SR();
      rec.lang = "tr-TR";
      rec.interimResults = true;
      let latest = "";
      rec.onstart = () => onStateChange(true);
      rec.onresult = (ev) => {
        let s = "";
        for (let i = 0; i < ev.results.length; i++) s += ev.results[i][0].transcript;
        latest = s.trim();
        if (latest) onLive(latest);
      };
      rec.onerror = () => {
        onStateChange(false);
        onFallback();
      };
      rec.onend = () => {
        onStateChange(false);
        if (latest) onFinal(latest);
      };
      rec.start();
      return rec;
    } catch {
      onStateChange(false);
      onFallback();
      return null;
    }
  }

  let globalRec = null;
  window.toggleVoice = function() {
    const btn = document.getElementById("mic-btn");
    if (state.isListening && globalRec) { globalRec.stop(); return; }
    globalRec = startRecognition(
      (txt) => parseAndApplyCommand(txt),
      (live) => showToast("Dinliyorum: " + live, true),
      (active) => {
        state.isListening = active;
        btn.classList.toggle("listening", active);
        btn.textContent = active ? "⏹ DİNLİYORUM... BİTİRMEK İÇİN BAS" : "🎤 MİKROFONA BAS VE KONUŞ (YAZ KIZIM)";
      },
      () => {
        document.getElementById("manual-cmd-box").style.display = "flex";
        const inp = document.getElementById("manual-cmd-input");
        if (inp) inp.focus();
        showToast("Ses servisi açılmadı; açılan kutudaki klavye mikrofonuyla yazdırabilirsiniz.");
      }
    );
  };

  let hiveRec = null;
  window.startHiveVoice = function(hiveId) {
    if (state.hiveVoiceListening && hiveRec) { hiveRec.stop(); return; }
    hiveRec = startRecognition(
      (txt) => parseAndApplyCommand(txt, hiveId),
      (live) => showToast("Kovana yazılıyor: " + live, true),
      (active) => { state.hiveVoiceListening = active; render(); },
      () => {
        const inp = document.getElementById("hn-txt");
        if (inp) inp.focus();
        showToast("Ses servisi açılmadı; alttaki not kutusuna klavye mikrofonundan konuşabilirsiniz.");
      }
    );
  };

  window.setTab = function(t) {
    if (state.tab === "camera" && t !== "camera") stopCam();
    state.tab = t;
    render();
    if (t === "camera") startCam();
  };
  window.setApiary = function(a) { state.selectedApiary = a; state.onlyRisky = false; render(); };
  window.toggleRisky = function() { state.onlyRisky = !state.onlyRisky; render(); };
  window.selectHive = function(id) { state.selectedHiveId = id; state.editingHive = false; render(); };
  window.toggleFlag = function(k) { state[k] = !state[k]; render(); };

  window.addApiary = function(e) {
    e.preventDefault();
    const val = document.getElementById("new-apiary-name").value.trim();
    if (!val) return;
    if (!state.apiaries.includes(val)) state.apiaries.push(val);
    state.selectedApiary = val; state.showNewApiary = false;
    saveAll(); render(); showToast(val + " arılığı eklendi.");
  };

  window.bulkAction = function(type) {
    const today = new Date().toISOString().split("T")[0];
    let count = 0;
    state.hives.forEach(h => {
      if (!h.isActive) return;
      if (state.selectedApiary !== "Tümü" && h.apiaryLocation !== state.selectedApiary) return;
      count++;
      if (type === "1. Kür Uygulandı") { h.varroaTreatment.firstCureDate = today; h.varroaTreatment.secondCureDate = ""; }
      else { h.feedingStatus = type; h.lastFeedingDate = today; }
      h.history.unshift({ id: "h-" + Date.now() + Math.random(), createdAt: new Date().toISOString(), category: type === "1. Kür Uygulandı" ? "Tedavi" : "Besleme", title: "Toplu İşlem: " + type, summary: h.apiaryLocation + " toplu işlemi uygulandı.", feedingAmount: 0, harvestKg: 0 });
    });
    state.showBulk = false;
    saveAll(); render(); showToast(count + " aktif kovana '" + type + "' işlendi.");
  };

  window.createHive = function(e) {
    e.preventDefault();
    const plate = document.getElementById("nh-plate").value.trim().toUpperCase();
    if (!plate) return;
    const h = makeHiveObj(plate, document.getElementById("nh-loc").value, document.getElementById("nh-name").value.trim(), {
      beeRace: document.getElementById("nh-race").value.trim(),
      queenYear: document.getElementById("nh-year").value.trim(),
      queenBreeder: document.getElementById("nh-breeder").value.trim(),
      originType: document.getElementById("nh-orig-type").value,
      originNote: document.getElementById("nh-orig-note").value.trim()
    });
    state.hives.unshift(h); state.selectedHiveId = h.id; state.showNewHive = false;
    saveAll(); render(); showToast(plate + " oluşturuldu.");
  };

  window.delHive = function(id) {
    const h = state.hives.find(x => x.id === id);
    if (!h || !confirm(h.plateCode + " kovanını silmek istediğinize emin misiniz?")) return;
    state.hives = state.hives.filter(x => x.id !== id);
    state.selectedHiveId = state.hives[0]?.id || null;
    saveAll(); render(); showToast(h.plateCode + " silindi.");
  };

  window.quickHiveAction = function(id, kind) {
    const h = state.hives.find(x => x.id === id); if (!h) return;
    const today = new Date().toISOString().split("T")[0];
    if (kind === "kek") { h.feedingStatus = "Kek Verildi"; h.lastFeedingDate = today; }
    if (kind === "surup") { h.feedingStatus = "Şurup Verildi"; h.lastFeedingDate = today; }
    if (kind === "lock") { h.hardware.winterClusterLock = !h.hardware.winterClusterLock; }
    if (kind === "cure1") { h.varroaTreatment.firstCureDate = today; h.varroaTreatment.secondCureDate = ""; }
    if (kind === "cure2") { h.varroaTreatment.firstCureDate = h.varroaTreatment.firstCureDate || today; h.varroaTreatment.secondCureDate = today; }
    h.history.unshift({ id: "h-" + Date.now(), createdAt: new Date().toISOString(), category: kind.startsWith("cure") ? "Tedavi" : kind === "lock" ? "Kontrol" : "Besleme", title: "Hızlı İşlem (" + kind.toUpperCase() + ")", summary: h.plateCode + " güncellendi.", feedingAmount: 0, harvestKg: 0 });
    saveAll(); render(); showToast(h.plateCode + " güncellendi.");
  };

  window.saveHiveEdits = function(e, id) {
    e.preventDefault();
    const h = state.hives.find(x => x.id === id); if (!h) return;
    h.customName = document.getElementById("eh-name").value.trim();
    h.apiaryLocation = document.getElementById("eh-loc").value;
    h.queenYear = document.getElementById("eh-year").value.trim();
    h.queenBreeder = document.getElementById("eh-breeder").value.trim();
    h.isTrustedBreeder = document.getElementById("eh-trusted").checked;
    h.isQueenless = document.getElementById("eh-queenless").checked;
    h.isActive = document.getElementById("eh-active").checked;
    h.status = h.isQueenless ? "alert" : "normal";
    h.originType = document.getElementById("eh-orig-type").value;
    h.originNote = document.getElementById("eh-orig-note").value.trim();
    h.colonyStrength = document.getElementById("eh-strength").value.trim();
    h.hardware.pollenTrapBottom = document.getElementById("eh-trap").value;
    h.hardware.doublePollenGrid = document.getElementById("eh-grid").value;
    h.hardware.coverType = document.getElementById("eh-cover").value;
    h.varroaTreatment.firstCureDate = document.getElementById("eh-c1").value;
    h.varroaTreatment.intervalDays = parseInt(document.getElementById("eh-int").value, 10) || 7;
    h.varroaTreatment.secondCureDate = document.getElementById("eh-c2").value;
    state.editingHive = false;
    saveAll(); render(); showToast(h.plateCode + " kaydedildi.");
  };

  window.saveVarroa = function(e, id) {
    e.preventDefault();
    const h = state.hives.find(x => x.id === id); if (!h) return;
    const method = document.getElementById("vr-method").value;
    const mites = Math.max(0, parseInt(document.getElementById("vr-count").value, 10) || 0);
    const pct = method.includes("Dip") ? mites : Math.round((mites / 300) * 1000) / 10;
    const high = method.includes("Dip") ? mites >= 10 : pct >= 3;
    h.status = high ? "alert" : (method.includes("Dip") ? mites >= 4 : pct >= 2) ? "attention" : "normal";
    h.history.unshift({
      id: "h-" + Date.now(), createdAt: new Date().toISOString(), category: "Hastalık",
      title: "Varroa Ölçümü (" + method + ")",
      summary: method.includes("Dip") ? (mites + " akar / 24 saat") : ("%" + pct + " (" + mites + " / 300 arı)"),
      feedingAmount: 0, harvestKg: 0
    });
    state.showVarroaCalc = false;
    saveAll(); render(); showToast("Varroa ölçümü kaydedildi.");
  };

  window.addHarvestOrNote = function(e, id) {
    e.preventDefault();
    const h = state.hives.find(x => x.id === id); if (!h) return;
    const cat = document.getElementById("hn-cat").value;
    const txt = document.getElementById("hn-txt").value.trim();
    const kg = parseFloat(document.getElementById("hn-kg").value) || 0;
    if (!txt && kg <= 0) return;
    h.history.unshift({ id: "h-" + Date.now(), createdAt: new Date().toISOString(), category: cat, title: cat + (kg > 0 ? " (" + kg + " kg)" : ""), summary: txt || (kg + " kg " + cat), feedingAmount: cat === "Besleme" ? kg : 0, harvestKg: cat === "Hasat" ? kg : 0 });
    saveAll(); render(); showToast(h.plateCode + " kaydı eklendi.");
  };

  window.addFinance = function(e) {
    e.preventDefault();
    const amt = parseFloat(document.getElementById("fn-amt").value);
    if (isNaN(amt) || amt <= 0) return;
    state.finance.unshift({ id: "f-" + Date.now(), date: document.getElementById("fn-date").value, type: document.getElementById("fn-type").value, category: document.getElementById("fn-cat").value, amountTl: amt, hivePlate: document.getElementById("fn-plate").value, note: document.getElementById("fn-note").value.trim() || "Kayıt" });
    saveAll(); render(); showToast("Finans kaydı eklendi.");
  };
  window.delFinance = function(id) { state.finance = state.finance.filter(x => x.id !== id); saveAll(); render(); };

  window.exportJson = function() {
    const blob = new Blob([JSON.stringify({ version: 2, hives: state.hives, apiaries: state.apiaries, finance: state.finance, generalLogs: state.logs }, null, 2)], { type: "application/json" });
    const a = document.createElement("a"); a.href = URL.createObjectURL(blob); a.download = "yaz-kizim-yedek-" + new Date().toISOString().split("T")[0] + ".json"; a.click();
  };
  window.exportCsv = function() {
    const escCsv = v => '"' + String(v ?? "").replace(/"/g, '""') + '"';
    const head = ["Plaka","İsim","Arılık","Sağlık Puanı","Ana Arı Yılı","Üretici","Köken","Güç","Besleme","1. Kür","2. Kür","Hasat (kg)"];
    const rows = state.hives.map(h => {
      const harv = h.history.reduce((s, x) => s + (x.harvestKg || 0), 0);
      return [h.plateCode, h.customName, h.apiaryLocation, healthScore(h), h.queenYear, h.queenBreeder, h.originType + ": " + h.originNote, h.colonyStrength, h.feedingStatus, h.varroaTreatment.firstCureDate || "-", h.varroaTreatment.secondCureDate || "-", harv.toFixed(1)].map(escCsv).join(";");
    });
    const blob = new Blob(["\uFEFF" + [head.map(escCsv).join(";"), ...rows].join("\r\n")], { type: "text/csv;charset=utf-8;" });
    const a = document.createElement("a"); a.href = URL.createObjectURL(blob); a.download = "yaz-kizim-rapor-" + new Date().toISOString().split("T")[0] + ".csv"; a.click();
  };
  window.importJsonFile = function(input) {
    const file = input.files[0]; if (!file) return;
    const r = new FileReader();
    r.onload = () => {
      try {
        const p = JSON.parse(String(r.result || ""));
        if (Array.isArray(p)) state.hives = p;
        else if (p && Array.isArray(p.hives)) { state.hives = p.hives; if (Array.isArray(p.apiaries)) state.apiaries = p.apiaries; if (Array.isArray(p.finance)) state.finance = p.finance; if (Array.isArray(p.generalLogs)) state.logs = p.generalLogs; }
        state.selectedHiveId = state.hives[0]?.id || null; saveAll(); render(); showToast("Yedek geri yüklendi!");
      } catch { showToast("Geçersiz JSON!"); }
    };
    r.readAsText(file, "utf-8");
  };
  window.copySummary = function() {
    const lines = ["*YAZ KIZIM ARILIK ÖZETİ (" + new Date().toLocaleDateString("tr-TR") + ")*", ...state.hives.map(h => `- ${h.plateCode} (${h.customName || "-"}) [${h.apiaryLocation}]: Sağlık ${healthScore(h)}/100 · ${h.colonyStrength} · ${h.feedingStatus}`)].join("\n");
    if (navigator.clipboard) navigator.clipboard.writeText(lines);
    showToast("WhatsApp özeti panoya kopyalandı!");
  };
  window.saveApiKey = function(e) {
    e.preventDefault();
    state.geminiKey = document.getElementById("gemini-key-inp").value.trim();
    localStorage.setItem(K_APIKEY, state.geminiKey);
    showToast("Plaka OCR API anahtarı kaydedildi.");
  };
  window.toggleManualBox = function() { const b = document.getElementById("manual-cmd-box"); b.style.display = b.style.display === "flex" ? "none" : "flex"; };
  window.submitManualCmd = function() { const inp = document.getElementById("manual-cmd-input"); parseAndApplyCommand(inp.value); inp.value = ""; };
  window._onSearch = function(val) { state.search = val; render(); };

  function render() {
    ["hives", "camera", "finance", "backup"].forEach(t => {
      document.getElementById("tab-" + t).className = "btn btn-sm " + (state.tab === t ? "btn-dark" : "");
    });
    const root = document.getElementById("app-root");

    if (state.tab === "camera") {
      root.innerHTML = `
        <div class="card" style="max-width:740px;margin:0 auto;width:100%;">
          <div class="row between">
            <h2 style="margin:0;">📷 Kovan Plaka Tara & Fotoğrafla Ekle</h2>
            <button class="btn btn-sm btn-dark" onclick="startCam()">Canlı Kamerayı Dene</button>
          </div>
          <div class="cam-box mt-2">
            <video id="cam-video" autoplay playsinline muted ${state.camStream ? "" : 'style="display:none;"'}></video>
            ${state.camStream ? '<div class="cam-guide"></div>' : '<div style="color:#E2E8F0;padding:20px;text-align:center;font-weight:700;font-size:13px;">Canlı kamera kapalıysa alttaki <b>"📷 Kamerayla Fotoğraf Çek"</b> butonunu kullanın (telefonda doğrudan kamera açılır).</div>'}
          </div>
          <div class="stat-box mt-2" style="font-weight:800;font-size:13px;">${esc(state.camStatusMsg || "Plakayı tarayın veya fotoğraf çekin.")}</div>
          <div class="grid-2 mt-2">
            ${state.camStream ? '<button class="btn btn-amber" onclick="captureCamFrame()">📷 Kareyi Çek ve Tara</button>' : ''}
            <label class="btn btn-dark">📷 Kamerayla Fotoğraf Çek<input type="file" accept="image/*" capture="environment" style="display:none;" onchange="onCamFilePick(this)"></label>
            <label class="btn">🖼️ Galeriden Fotoğraf Seç<input type="file" accept="image/*" style="display:none;" onchange="onCamFilePick(this)"></label>
          </div>
          ${state.camPhotoDataUrl ? `<img src="${state.camPhotoDataUrl}" style="width:100%;max-height:180px;object-fit:cover;border-radius:12px;margin-top:10px;border:2px solid #0F172A;" />` : ""}
          <form class="stat-box mt-3" onsubmit="openOrCreateFromCam(event)">
            <div class="stat-label">Kayıtlı Kovanlara Hızlı Dokun veya Plaka Yaz</div>
            <div class="row mt-2">
              ${state.hives.slice(0, 8).map(h => `<button type="button" class="btn btn-sm" onclick="camPickQuickPlate('${esc(h.plateCode)}')">${esc(h.plateCode)}</button>`).join("")}
            </div>
            <input id="cam-plate-input" class="mt-2" style="font-size:20px;font-family:monospace;text-transform:uppercase;" value="${esc(state.camDetectedPlate)}" placeholder="Örn: 12 veya K-012" />
            <div style="display:grid;grid-template-columns:repeat(6,1fr);gap:6px;margin-top:8px;">
              ${["1","2","3","4","5","6","7","8","9","0","K-","CLR"].map(k => `<button type="button" class="btn btn-sm" onclick="camAppendDigit('${k}')">${k === "CLR" ? "Sil" : k}</button>`).join("")}
            </div>
            <button class="btn btn-green mt-3" style="width:100%;">✅ Kovanı Aç / Yoksa Yeni Kovan Ekle</button>
          </form>
        </div>`;
      if (state.camStream) {
        const v = document.getElementById("cam-video");
        if (v && v.srcObject !== state.camStream) { v.srcObject = state.camStream; v.play().catch(() => {}); }
      }
      return;
    }

    if (state.tab === "finance") {
      const inc = state.finance.filter(x => x.type === "income").reduce((s, x) => s + x.amountTl, 0);
      const exp = state.finance.filter(x => x.type === "expense").reduce((s, x) => s + x.amountTl, 0);
      const harv = state.hives.reduce((s, h) => s + h.history.reduce((hs, i) => hs + (i.harvestKg || 0), 0), 0);
      root.innerHTML = `
        <div class="grid-4">
          <div class="stat-box ok-box"><div class="stat-label">Gelir</div><div class="stat-val">${inc.toLocaleString("tr-TR")} ₺</div></div>
          <div class="stat-box danger-box"><div class="stat-label">Gider</div><div class="stat-val">${exp.toLocaleString("tr-TR")} ₺</div></div>
          <div class="stat-box"><div class="stat-label">Net Kâr</div><div class="stat-val">${(inc-exp).toLocaleString("tr-TR")} ₺</div></div>
          <div class="stat-box warn-box"><div class="stat-label">Toplam Hasat</div><div class="stat-val">${harv.toFixed(1)} kg</div></div>
        </div>
        <div class="grid-main">
          <form class="card" onsubmit="addFinance(event)">
            <h2 style="margin-top:0;">Gelir / Gider Ekle</h2>
            <div class="grid-2"><select id="fn-type"><option value="income">+ Gelir</option><option value="expense">- Gider</option></select><input id="fn-amt" type="number" required min="1" step="0.01" placeholder="Tutar (TL)" /></div>
            <div class="grid-2 mt-2"><input id="fn-cat" value="Bal Satışı" placeholder="Kategori" /><input id="fn-date" type="date" value="${new Date().toISOString().split("T")[0]}" /></div>
            <div class="grid-2 mt-2"><select id="fn-plate"><option value="">Genel Arılık</option>${state.hives.map(h => `<option value="${esc(h.plateCode)}">${esc(h.plateCode)}</option>`).join("")}</select><input id="fn-note" placeholder="Açıklama" /></div>
            <button class="btn btn-dark mt-3" style="width:100%;">Kaydet</button>
          </form>
          <div class="card">
            <h2 style="margin-top:0;">Gelir-Gider Defteri</h2>
            <table><thead><tr><th>Tarih</th><th>Tür</th><th>Açıklama</th><th>Tutar</th><th></th></tr></thead>
            <tbody>${state.finance.map(f => `<tr><td>${esc(f.date)}</td><td>${f.type === "income" ? "GELİR" : "GİDER"}</td><td>${esc(f.category)} - ${esc(f.note)}</td><td style="font-weight:800;">${f.amountTl.toLocaleString("tr-TR")} ₺</td><td><button class="btn btn-sm" onclick="delFinance('${esc(f.id)}')">Sil</button></td></tr>`).join("")}</tbody></table>
          </div>
        </div>`;
      return;
    }

    if (state.tab === "backup") {
      root.innerHTML = `
        <div class="card">
          <h2 style="margin-top:0;">Tam Yedekleme ve Excel Raporu</h2>
          <div class="grid-2 mt-2">
            <button class="btn btn-dark" onclick="exportJson()">⬇️ Tam Yedek İndir (JSON)</button>
            <button class="btn btn-green" onclick="exportCsv()">📊 Excel / CSV Raporu İndir</button>
            <label class="btn">⬆️ Yedekten Geri Yükle (JSON)<input type="file" accept=".json" style="display:none;" onchange="importJsonFile(this)"></label>
            <button class="btn btn-amber" onclick="copySummary()">📋 WhatsApp / Not Özeti Kopyala</button>
          </div>
        </div>
        <form class="card" onsubmit="saveApiKey(event)">
          <h3 style="margin-top:0;">İsteğe Bağlı: Yapay Zekâ Plaka OCR Anahtarı</h3>
          <p style="font-size:12px;color:#475569;">İnternet varken kamerayla metal plaka yazısını otomatik okutmak isterseniz Gemini API anahtarınızı buraya kaydedebilirsiniz.</p>
          <div class="row"><input id="gemini-key-inp" type="password" value="${esc(state.geminiKey)}" placeholder="AIza..." style="flex:1;" /><button class="btn btn-dark">Anahtarı Kaydet</button></div>
        </form>`;
      return;
    }

    const visibleByApiary = state.selectedApiary === "Tümü" ? state.hives : state.hives.filter(h => h.apiaryLocation === state.selectedApiary);
    const activeList = visibleByApiary.filter(h => h.isActive);
    const avgScore = activeList.length ? Math.round(activeList.reduce((s, h) => s + healthScore(h), 0) / activeList.length) : 0;
    const riskyCount = activeList.filter(h => h.isQueenless || h.status !== "normal").length;
    const dueCount = activeList.filter(h => { const c = cureInfo(h.varroaTreatment); return c.st === "due" || c.st === "soon"; }).length;

    const filtered = visibleByApiary.filter(h => {
      if (state.onlyRisky && !h.isQueenless && h.status === "normal" && cureInfo(h.varroaTreatment).st !== "due") return false;
      const q = state.search.trim().toLowerCase();
      if (!q) return true;
      return (h.plateCode + " " + h.customName + " " + h.queenBreeder + " " + h.originNote).toLowerCase().includes(q);
    });

    const activeHive = state.hives.find(h => h.id === state.selectedHiveId) || filtered[0] || state.hives[0];
    const qc = activeHive ? queenColor(activeHive.queenYear) : null;
    const ci = activeHive ? cureInfo(activeHive.varroaTreatment) : null;

    root.innerHTML = `
      <div class="row">
        ${["Tümü", ...state.apiaries].map(a => `<button class="btn ${state.selectedApiary === a && !state.onlyRisky ? "btn-dark" : ""}" onclick="setApiary('${esc(a)}')">${esc(a)}</button>`).join("")}
        <button class="btn" onclick="toggleFlag('showNewApiary')">+ Arılık Ekle</button>
        <button class="btn btn-amber" style="margin-left:auto;" onclick="toggleFlag('showBulk')">💉 Toplu İşlem</button>
      </div>

      ${state.showNewApiary ? `<form class="card row" onsubmit="addApiary(event)"><input id="new-apiary-name" required placeholder="Yeni arılık adı" style="flex:1;" /><button class="btn btn-dark">Kaydet</button></form>` : ""}
      ${state.showBulk ? `<div class="card warn-box"><div style="font-weight:900;margin-bottom:8px;">TOPLU İŞLEM (${esc(state.selectedApiary)})</div><div class="grid-4" style="grid-template-columns:repeat(auto-fit,minmax(180px,1fr));"><button class="btn" onclick="bulkAction('Kek Verildi')">Hepsine Kek Verildi</button><button class="btn" onclick="bulkAction('Şurup Verildi')">Hepsine Şurup Verildi</button><button class="btn btn-red" onclick="bulkAction('1. Kür Uygulandı')">Hepsine 1. Kür Uygulandı</button></div></div>` : ""}

      <div class="grid-4">
        <div class="stat-box"><div class="stat-label">Aktif Kovan</div><div class="stat-val">${activeList.length}</div><div class="stat-sub">Toplam ${visibleByApiary.length}</div></div>
        <div class="stat-box ok-box"><div class="stat-label">Ort. Sağlık</div><div class="stat-val">${avgScore} / 100</div><div class="stat-sub">Koloni puanı</div></div>
        <button class="stat-box ${riskyCount ? "danger-box" : "ok-box"}" style="text-align:left;cursor:pointer;" onclick="toggleRisky()"><div class="stat-label">Ana Arısız / Riskli</div><div class="stat-val">${riskyCount}</div><div class="stat-sub">Filtrelemek için bas</div></button>
        <div class="stat-box ${dueCount ? "warn-box" : ""}"><div class="stat-label">Yaklaşan Tedavi</div><div class="stat-val">${dueCount} Kür</div><div class="stat-sub">Oksalik Asit</div></div>
      </div>

      <div class="grid-main">
        <div class="card">
          <div class="row between">
            <h2 style="margin:0;">Kovanlar (${filtered.length})</h2>
            <button class="btn btn-dark btn-sm" onclick="toggleFlag('showNewHive')">+ Yeni Kovan</button>
          </div>
          ${state.showNewHive ? `
            <form class="mt-3 stat-box" onsubmit="createHive(event)">
              <div class="grid-2"><input id="nh-plate" required placeholder="Plaka (K-055)" /><input id="nh-name" placeholder="İsim (Kaan)" /></div>
              <select id="nh-loc" class="mt-2">${state.apiaries.map(a => `<option>${esc(a)}</option>`).join("")}</select>
              <div class="grid-2 mt-2"><input id="nh-race" value="Kafkas Melezi" /><input id="nh-year" value="2026" /></div>
              <input id="nh-breeder" class="mt-2" placeholder="Ana Arı Üreticisi" />
              <div class="grid-2 mt-2"><select id="nh-orig-type"><option>Satın Alındı</option><option>Bölme</option><option>Birleştirme</option><option>Oğul</option></select><input id="nh-orig-note" placeholder="Köken notu" /></div>
              <button class="btn btn-dark mt-2" style="width:100%;">Kovanı Kaydet</button>
            </form>` : ""}
          <input class="mt-3" placeholder="Plaka, isim veya soy ara..." value="${esc(state.search)}" oninput="window._onSearch(this.value)" />
          <div class="mt-3" style="max-height:480px;overflow:auto;">
            ${filtered.map(h => {
              const q = queenColor(h.queenYear);
              const c = cureInfo(h.varroaTreatment);
              return `<button class="hive-item ${activeHive && activeHive.id === h.id ? "active" : ""}" onclick="selectHive('${esc(h.id)}')">
                <div class="row between">
                  <div class="row"><span class="dot" style="background:${q.hex};"></span><strong>${esc(h.plateCode)}${h.customName ? " · " + esc(h.customName) : ""}</strong>${h.isTrustedBreeder ? "⭐" : ""}${h.hardware.winterClusterLock ? "🔒" : ""}</div>
                  <span class="badge ${h.status === "alert" ? "badge-alert" : h.status === "attention" ? "badge-warn" : "badge-ok"}">${healthScore(h)}/100</span>
                </div>
                <div style="font-size:12px;color:#475569;margin-top:4px;font-weight:700;">${esc(h.apiaryLocation)} · ${esc(h.originType)}: ${esc(h.originNote)}</div>
                <div style="font-size:11px;font-weight:800;margin-top:4px;color:${c.st === "due" ? "#B91C1C" : "#0F172A"};">${esc(h.feedingStatus)} · ${esc(c.text)}</div>
              </button>`;
            }).join("")}
          </div>
          ${state.logs.length ? `<div class="mt-3" style="border-top:2px solid #0F172A;padding-top:10px;"><h3 style="margin:0 0 6px;">Genel Arılık Günlüğü</h3>${state.logs.slice(0,5).map(l => `<div style="font-size:12px;padding:4px 0;border-bottom:1px solid #E2E8F0;"><b>${esc(l.apiaryLocation)}:</b> ${esc(l.text)}</div>`).join("")}</div>` : ""}
        </div>

        ${activeHive ? `
          <div class="card">
            <div class="row between">
              <div>
                <div style="font-size:12px;font-weight:800;color:#475569;">${esc(activeHive.apiaryLocation)} · ${esc(activeHive.beeRace)}</div>
                <h1 style="margin:4px 0;font-size:28px;">${esc(activeHive.plateCode)}${activeHive.customName ? " — " + esc(activeHive.customName) : ""}</h1>
              </div>
              <div class="stat-box"><div class="stat-label">Sağlık</div><div class="stat-val">${healthScore(activeHive)}/100</div></div>
            </div>

            <button class="btn ${state.hiveVoiceListening ? "btn-red" : "btn-amber"} mt-2" style="width:100%;font-size:14px;" onclick="startHiveVoice('${esc(activeHive.id)}')">
              ${state.hiveVoiceListening ? "⏹ DİNLİYORUM — KONUŞMANIZ BU KOVANA YAZILACAK..." : "🎤 " + esc(activeHive.plateCode) + " KOVANINA SESLİ BİLGİ GİR (YAZIYA ÇEVİR)"}
            </button>

            ${activeHive.isQueenless ? `<div class="stat-box danger-box mt-2" style="font-weight:800;">⚠️ ANA ARISIZ / RİSKLİ KOLONİ: Acil kontrol gerekiyor!</div>` : ""}
            ${activeHive.hardware.winterClusterLock ? `<div class="stat-box blue-box mt-2" style="font-weight:800;">🔒 SALKIMDA — ÇERÇEVELERE DOKUNMA KİLİDİ AKTİF</div>` : ""}

            <div class="row mt-2">
              <button class="btn" style="flex:1;" onclick="toggleFlag('editingHive')">${state.editingHive ? "Düzenlemeyi Kapat" : "✏️ Soy / Donanım / Kür Düzenle"}</button>
              <button class="btn" onclick="toggleFlag('showVarroaCalc')">🔬 Varroa</button>
              <button class="btn" style="color:#B91C1C;" onclick="delHive('${esc(activeHive.id)}')">🗑️</button>
            </div>

            ${state.showVarroaCalc ? `
              <form class="stat-box mt-2" onsubmit="saveVarroa(event,'${esc(activeHive.id)}')">
                <div style="font-weight:800;font-size:12px;margin-bottom:6px;">Varroa Yoğunluk Hesaplayıcı</div>
                <div class="grid-2"><select id="vr-method"><option>Alkol Yıkama (300 Arı)</option><option>Şeker Pudrası (300 Arı)</option><option>Dip Tahtası (24 Saat)</option></select><input id="vr-count" type="number" min="0" value="2" placeholder="Akar sayısı" /></div>
                <button class="btn btn-dark mt-2" style="width:100%;">Varroa Sonucunu Kaydet</button>
              </form>` : ""}

            ${state.editingHive ? `
              <form class="stat-box mt-3" onsubmit="saveHiveEdits(event,'${esc(activeHive.id)}')">
                <div class="grid-2">
                  <div><label style="font-size:11px;font-weight:800;">Özel İsim</label><input id="eh-name" value="${esc(activeHive.customName)}" /></div>
                  <div><label style="font-size:11px;font-weight:800;">Arılık</label><select id="eh-loc">${state.apiaries.map(a => `<option ${a === activeHive.apiaryLocation ? "selected" : ""}>${esc(a)}</option>`).join("")}</select></div>
                  <div><label style="font-size:11px;font-weight:800;">Ana Arı Yılı</label><input id="eh-year" value="${esc(activeHive.queenYear)}" /></div>
                  <div><label style="font-size:11px;font-weight:800;">Ana Arı Üreticisi</label><input id="eh-breeder" value="${esc(activeHive.queenBreeder)}" /></div>
                </div>
                <div class="row mt-2">
                  <label style="font-size:12px;font-weight:800;"><input type="checkbox" id="eh-trusted" style="width:auto;min-height:auto;" ${activeHive.isTrustedBreeder ? "checked" : ""}/> ⭐ Güvenilir Damızlık</label>
                  <label style="font-size:12px;font-weight:800;"><input type="checkbox" id="eh-queenless" style="width:auto;min-height:auto;" ${activeHive.isQueenless ? "checked" : ""}/> ⚠️ Ana Arısız</label>
                  <label style="font-size:12px;font-weight:800;"><input type="checkbox" id="eh-active" style="width:auto;min-height:auto;" ${activeHive.isActive ? "checked" : ""}/> Aktif Kovan</label>
                </div>
                <div class="grid-2 mt-2">
                  <select id="eh-orig-type">${["Satın Alındı","Bölme","Birleştirme","Oğul"].map(o => `<option ${o === activeHive.originType ? "selected" : ""}>${o}</option>`).join("")}</select>
                  <input id="eh-orig-note" value="${esc(activeHive.originNote)}" placeholder="Bölme/Birleştirme geçmişi" />
                  <input id="eh-strength" value="${esc(activeHive.colonyStrength)}" placeholder="Koloni gücü" />
                  <select id="eh-trap">${["Var - Açık","Var - Kapalı","Standart Altlık"].map(o => `<option ${o === activeHive.hardware.pollenTrapBottom ? "selected" : ""}>${o}</option>`).join("")}</select>
                  <select id="eh-grid">${["Açık","Kapalı","Yok"].map(o => `<option ${o === activeHive.hardware.doublePollenGrid ? "selected" : ""}>${o}</option>`).join("")}</select>
                  <select id="eh-cover">${["Naylon Çuval","Bez","Strafor"].map(o => `<option ${o === activeHive.hardware.coverType ? "selected" : ""}>${o}</option>`).join("")}</select>
                </div>
                <div class="grid-2 mt-2" style="grid-template-columns:1fr 90px 1fr;">
                  <div><label style="font-size:11px;font-weight:800;">1. Kür</label><input id="eh-c1" type="date" value="${esc(activeHive.varroaTreatment.firstCureDate || "")}" /></div>
                  <div><label style="font-size:11px;font-weight:800;">Gün</label><input id="eh-int" type="number" value="${activeHive.varroaTreatment.intervalDays || 7}" /></div>
                  <div><label style="font-size:11px;font-weight:800;">2. Kür</label><input id="eh-c2" type="date" value="${esc(activeHive.varroaTreatment.secondCureDate || "")}" /></div>
                </div>
                <button class="btn btn-dark mt-3" style="width:100%;">Değişiklikleri Kaydet</button>
              </form>
            ` : `
              <div class="grid-2 mt-2">
                <div class="stat-box">
                  <div class="stat-label">Ana Arı Kartı</div>
                  <div class="row mt-2"><span class="dot" style="background:${qc.hex};"></span><b>${esc(qc.label)}</b> ${activeHive.isTrustedBreeder ? "⭐ Damızlık" : ""}</div>
                  <div class="stat-sub">Üretici: ${esc(activeHive.queenBreeder)}</div>
                </div>
                <div class="stat-box">
                  <div class="stat-label">Köken & Soy</div>
                  <div style="font-weight:800;margin-top:4px;">${esc(activeHive.originType)}</div>
                  <div class="stat-sub">${esc(activeHive.originNote)} · ${esc(activeHive.colonyStrength)}</div>
                </div>
              </div>
              <div class="stat-box mt-2">
                <div style="font-size:12px;font-weight:800;">Donanım: ${esc(activeHive.hardware.pollenTrapBottom)} · Izgara: ${esc(activeHive.hardware.doublePollenGrid)} · Örtü: ${esc(activeHive.hardware.coverType)}</div>
                <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin-top:8px;">
                  <button class="btn" onclick="quickHiveAction('${esc(activeHive.id)}','kek')">✓ Kek Verildi</button>
                  <button class="btn" onclick="quickHiveAction('${esc(activeHive.id)}','surup')">✓ Şurup Verildi</button>
                  <button class="btn ${activeHive.hardware.winterClusterLock ? "btn-blue" : ""}" onclick="quickHiveAction('${esc(activeHive.id)}','lock')">${activeHive.hardware.winterClusterLock ? "🔒 Kilitli" : "🔓 Salkım Kilitle"}</button>
                </div>
              </div>
              <div class="stat-box ${ci.st === "due" ? "danger-box" : ci.st === "soon" ? "warn-box" : ""} mt-2">
                <div class="row between"><b>💉 ${esc(activeHive.varroaTreatment.treatmentName)}</b><b>${esc(ci.text)}</b></div>
                <div class="grid-2 mt-2">
                  <button class="btn" onclick="quickHiveAction('${esc(activeHive.id)}','cure1')">1. Kür Uygulandı</button>
                  <button class="btn btn-dark" onclick="quickHiveAction('${esc(activeHive.id)}','cure2')">2. Kür Tamamlandı</button>
                </div>
              </div>
            `}

            <form class="stat-box mt-3" onsubmit="addHarvestOrNote(event,'${esc(activeHive.id)}')">
              <div style="font-weight:800;font-size:12px;margin-bottom:6px;">Hızlı Bakım / Hasat / Besleme Kaydı Ekle</div>
              <div class="grid-2" style="grid-template-columns:130px 1fr 90px;">
                <select id="hn-cat"><option>Kontrol</option><option>Besleme</option><option>Hasat</option><option>Tedavi</option><option>Ana Arı</option></select>
                <input id="hn-txt" placeholder="Gözlem notu yazın veya klavyeden dikte edin..." />
                <input id="hn-kg" type="number" step="0.1" placeholder="kg" />
              </div>
              <button class="btn btn-amber mt-2" style="width:100%;">Kovan Geçmişine Ekle</button>
            </form>

            <h3 class="mt-3">Kovan Geçmişi (${activeHive.history.length})</h3>
            <div>
              ${activeHive.history.map(item => `<div class="hist-item">
                <div class="row between"><b style="color:#B45309;font-size:12px;">${esc(item.category)}</b><span style="font-size:11px;color:#475569;font-family:monospace;">${new Date(item.createdAt).toLocaleString("tr-TR")}</span></div>
                <div style="font-weight:800;font-size:14px;">${esc(item.title)}</div>
                <div style="font-size:13px;color:#1E293B;">${esc(item.summary)}</div>
                ${item.photoDataUrl ? `<img src="${item.photoDataUrl}" style="width:100%;max-width:260px;height:140px;object-fit:cover;border-radius:10px;margin-top:6px;border:1px solid #94A3B8;" />` : ""}
              </div>`).join("")}
            </div>
          </div>
        ` : ""}
      </div>`;
  }

  render();
})();
</script>
</body>
</html>
