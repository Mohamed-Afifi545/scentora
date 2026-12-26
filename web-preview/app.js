// Sillage Interactive Mobile Preview — Full Feature Parity with Flutter App

const STORE_KEY = 'sillage_web_state_v1';

let state = loadState();
let ui = {
  tab: 'wardrobe', // wardrobe | categories | layering | pick
  detailPerfumeId: null,
  editPerfumeId: null, // null = closed, 'new' = add, id = edit
  searchQuery: '',
  selectedCatId: null,
  favoritesOnly: false,
  selectedNote: null,
  layeringSubtab: 'discover', // discover | saved
  pickCatId: null,
  pickWeather: 'mild',
  pickCombo: false,
  pickRevealed: false,
  pickIndex: 0,
};

function loadState() {
  try {
    const raw = localStorage.getItem(STORE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw);
      if (parsed && Array.isArray(parsed.perfumes)) return parsed;
    }
  } catch (_) {}
  return {
    perfumes: JSON.parse(JSON.stringify(SAMPLE_WARDROBE)),
    categories: JSON.parse(JSON.stringify(DEFAULT_CATEGORIES)),
    savedCombos: [],
    isArabic: false,
    isDark: false,
    geminiApiKey: '',
  };
}

function saveState() {
  try {
    localStorage.setItem(STORE_KEY, JSON.stringify(state));
  } catch (_) {}
}

function t(en, ar) {
  return state.isArabic ? ar : en;
}

function esc(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function showToast(msg) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.classList.remove('hidden');
  clearTimeout(window._toastTimer);
  window._toastTimer = setTimeout(() => el.classList.add('hidden'), 2400);
}

function bottleSvg(perfume, size = 100) {
  if (perfume.imageData) {
    return `<img src="${perfume.imageData}" alt="${esc(perfume.name)}" />`;
  }
  const primary = getAccordColor(perfume.accords?.[0]?.name || 'Woody');
  const monogram = (perfume.brand || 'S').trim().charAt(0).toUpperCase();
  const isDark = state.isDark;
  const labelBg = isDark ? '#1F1A17' : '#FFFCF7';
  const labelTxt = isDark ? '#EBD9B7' : '#231B15';
  return `
    <svg width="${size}" height="${size * 1.15}" viewBox="0 0 100 115" fill="none" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="cap_${esc(perfume.id)}" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0%" stop-color="#B8924A" stop-opacity="0.8"/>
          <stop offset="50%" stop-color="#F3DFB3"/>
          <stop offset="100%" stop-color="#B8924A"/>
        </linearGradient>
      </defs>
      <rect x="34" y="4" width="32" height="19" rx="4" fill="url(#cap_${esc(perfume.id)})"/>
      <rect x="40" y="23" width="20" height="8" fill="#B8924A"/>
      <rect x="12" y="31" width="76" height="78" rx="11" fill="${isDark ? 'rgba(255,255,255,0.08)' : 'rgba(255,255,255,0.75)'}" stroke="${isDark ? 'rgba(255,255,255,0.22)' : 'rgba(35,27,21,0.16)'}" stroke-width="1.4"/>
      <rect x="17" y="42" width="66" height="61" rx="7" fill="${primary}" fill-opacity="0.86"/>
      <rect x="26" y="53" width="48" height="36" rx="4" fill="${labelBg}" stroke="#B8924A" stroke-opacity="0.7" stroke-width="1"/>
      <text x="50" y="77" text-anchor="middle" fill="${labelTxt}" font-family="Georgia, serif" font-weight="700" font-size="20">${esc(monogram)}</text>
      <rect x="19" y="36" width="5" height="64" rx="2.5" fill="white" fill-opacity="${isDark ? '0.16' : '0.45'}"/>
    </svg>
  `;
}

function bottleBgStyle(perfume) {
  const c1 = getAccordColor(perfume.accords?.[0]?.name || 'Woody');
  const c2 = getAccordColor(perfume.accords?.[1]?.name || 'Amber');
  return `background: linear-gradient(135deg, ${c1}26 0%, ${c2}14 100%);`;
}

function getFilteredPerfumes() {
  return state.perfumes.filter(p => {
    if (ui.favoritesOnly && !p.isFavorite) return false;
    if (ui.selectedCatId && !(p.categoryIds || []).includes(ui.selectedCatId)) return false;
    if (ui.selectedNote) {
      const target = ui.selectedNote.toLowerCase();
      const ok = getAllNotes(p).some(n => n.toLowerCase().includes(target)) ||
        (p.accords || []).some(a => a.name.toLowerCase().includes(target));
      if (!ok) return false;
    }
    if (ui.searchQuery.trim()) {
      const q = ui.searchQuery.trim().toLowerCase();
      const ok = p.name.toLowerCase().includes(q) ||
        p.brand.toLowerCase().includes(q) ||
        getAllNotes(p).some(n => n.toLowerCase().includes(q)) ||
        (p.accords || []).some(a => a.name.toLowerCase().includes(q));
      if (!ok) return false;
    }
    return true;
  });
}

function render() {
  document.body.classList.toggle('dark', state.isDark);
  document.body.classList.toggle('rtl', state.isArabic);
  document.documentElement.dir = state.isArabic ? 'rtl' : 'ltr';
  document.documentElement.lang = state.isArabic ? 'ar' : 'en';

  const root = document.getElementById('appRoot');

  if (ui.editPerfumeId !== null) {
    root.innerHTML = renderAddEditScreen();
    bindAddEditEvents();
    return;
  }

  if (ui.detailPerfumeId !== null) {
    root.innerHTML = renderDetailScreen();
    bindDetailEvents();
    return;
  }

  let bodyHtml = '';
  if (ui.tab === 'wardrobe') bodyHtml = renderWardrobe();
  else if (ui.tab === 'categories') bodyHtml = renderCategories();
  else if (ui.tab === 'layering') bodyHtml = renderLayeringStudio();
  else bodyHtml = renderPickForMe();

  const showFab = ui.tab === 'wardrobe' || ui.tab === 'categories';

  root.innerHTML = `
    <header class="app-header">
      <div class="row" style="gap:10px;min-width:0">
        <img src="logo.png" alt="Scentora" style="width:36px;height:36px;border-radius:10px;object-fit:cover;border:1px solid var(--border);flex-shrink:0" />
        <div style="min-width:0">
          <div class="brand-title">${t('Scentora', 'سينتورا')}</div>
          <div class="brand-sub" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${t('Perfume Wardrobe & Layering Studio', 'خزانة العطور واستوديو اللايرنج')}</div>
        </div>
      </div>
      <div class="header-actions">
        <button class="icon-btn gold-text" id="btnLang">${state.isArabic ? 'EN' : 'عربي'}</button>
        <button class="icon-btn" id="btnTheme" title="Theme">${state.isDark ? '☀️' : '🌙'}</button>
        <button class="icon-btn" id="btnSettings" title="Settings">⚙️</button>
      </div>
    </header>
    <main class="screen-body" id="screenBody">${bodyHtml}</main>
    ${showFab ? `<button class="fab" id="btnFab">＋ ${t('Add Perfume', 'إضافة عطر')}</button>` : ''}
    <nav class="bottom-nav">
      <button class="nav-item ${ui.tab === 'wardrobe' ? 'active' : ''}" data-tab="wardrobe">
        <span class="nav-icon">🧴</span><span>${t('Wardrobe', 'عطورى')}</span>
      </button>
      <button class="nav-item ${ui.tab === 'categories' ? 'active' : ''}" data-tab="categories">
        <span class="nav-icon">🏷️</span><span>${t('Occasions', 'المناسبات')}</span>
      </button>
      <button class="nav-item ${ui.tab === 'layering' ? 'active' : ''}" data-tab="layering">
        <span class="nav-icon">✨</span><span>${t('Layering', 'لايرنج')}</span>
      </button>
      <button class="nav-item ${ui.tab === 'pick' ? 'active' : ''}" data-tab="pick">
        <span class="nav-icon">🎯</span><span>${t('Pick Today', 'اختارلي')}</span>
      </button>
    </nav>
  `;

  bindMainEvents();
}

function renderWardrobe() {
  const list = getFilteredPerfumes();
  const catChips = state.categories.map(c => `
    <button class="chip ${ui.selectedCatId === c.id ? 'active' : ''}" data-cat-filter="${c.id}">
      ${c.icon} ${esc(state.isArabic ? c.nameAr : c.nameEn)}
    </button>
  `).join('');

  const cards = list.map(p => {
    const primary = p.accords?.[0]?.name || 'Woody';
    const color = getAccordColor(primary);
    const cat = state.categories.find(c => (p.categoryIds || []).includes(c.id));
    return `
      <div class="perfume-card" data-open-perfume="${p.id}">
        <div class="bottle-wrap" style="${bottleBgStyle(p)}">
          ${bottleSvg(p, 84)}
          <span class="conc-badge">${esc(p.concentration)}</span>
          <button class="fav-btn ${p.isFavorite ? 'active' : ''}" data-toggle-fav="${p.id}">
            ${p.isFavorite ? '♥' : '♡'}
          </button>
        </div>
        <div class="card-brand">${esc(p.brand)}</div>
        <div class="card-name">${esc(p.name)}</div>
        <div class="card-tags">
          <span class="pill" style="background:${color}28;color:${color}">${esc(primary)}</span>
          ${cat ? `<span class="pill pill-muted">${esc(state.isArabic ? cat.nameAr : cat.nameEn)}</span>` : ''}
        </div>
      </div>
    `;
  }).join('');

  return `
    <div class="search-box">
      <input class="search-input" id="wardrobeSearch" value="${esc(ui.searchQuery)}"
        placeholder="${t('Search by perfume, brand, or note...', 'ابحثي باسم العطر، البراند، أو النوتة...')}" />
    </div>
    ${ui.selectedNote ? `
      <div style="margin-bottom:10px">
        <button class="chip active" id="btnClearNote">🌸 ${t('Note', 'النوتة')}: ${esc(ui.selectedNote)} ✕</button>
      </div>
    ` : ''}
    <div class="chips-row">
      <button class="chip ${!ui.favoritesOnly && !ui.selectedCatId ? 'active' : ''}" data-cat-filter="ALL">
        ${t('All', 'الكل')} (${state.perfumes.length})
      </button>
      <button class="chip ${ui.favoritesOnly ? 'active' : ''}" id="btnFavFilter">
        ♥ ${t('Favorites', 'المفضلة')}
      </button>
      ${catChips}
    </div>
    ${list.length === 0 ? `
      <div class="card" style="text-align:center;padding:34px 18px">
        <div style="font-size:34px;margin-bottom:8px">✨</div>
        <div style="font-weight:700;margin-bottom:6px">${state.perfumes.length === 0 ? t('Your perfume wardrobe is empty', 'خزانة عطورك فاضية حالياً') : t('No perfumes match your filter', 'مفيش عطور مطابقة للبحث ده')}</div>
        <div class="muted" style="margin-bottom:14px">${t('Add your perfumes in real time or clear active filters.', 'ضيفي عطورك في أي وقت أو امسحي الفلاتر.')}</div>
        <button class="btn btn-primary btn-sm" id="btnEmptyAction">${state.perfumes.length === 0 ? t('+ Add Perfume', '+ إضافة عطر') : t('Clear Filters', 'مسح الفلاتر')}</button>
      </div>
    ` : `<div class="perfume-grid">${cards}</div>`}
  `;
}

function renderDetailScreen() {
  const p = state.perfumes.find(x => x.id === ui.detailPerfumeId);
  if (!p) { ui.detailPerfumeId = null; return ''; }

  const cats = state.categories.filter(c => (p.categoryIds || []).includes(c.id));
  const recs = recommendFor(p, state.perfumes, 5);
  const accords = [...(p.accords || [])].sort((a, b) => b.intensity - a.intensity);
  const maxAcc = accords[0]?.intensity || 1;
  const fragUrl = p.fragranticaUrl?.trim() || `https://www.fragrantica.com/search/?query=${encodeURIComponent(p.brand + ' ' + p.name)}`;

  const accordHtml = accords.map(a => {
    const bg = getAccordColor(a.name);
    const fg = getAccordTextColor(bg);
    const w = Math.max(36, Math.round((a.intensity / maxAcc) * 100));
    return `
      <div class="accord-row">
        <div class="accord-bar" style="width:${w}%;background:${bg};color:${fg}">
          <span>${esc(a.name)}</span>
          <span style="opacity:0.8;font-size:11px">${Math.round(a.intensity * 100)}%</span>
        </div>
      </div>
    `;
  }).join('');

  const renderTier = (label, icon, notes, color) => `
    <div class="pyramid-tier">
      <div class="pyramid-label" style="color:${color}">${icon} ${label}</div>
      <div class="note-chips">
        ${(notes && notes.length) ? notes.map(n => `<button class="note-chip" data-tap-note="${esc(n)}">${esc(n)}</button>`).join('') : '<span class="muted">—</span>'}
      </div>
    </div>
  `;

  const meter = (label, val, color) => `
    <div>
      <div class="meter-head"><span>${label}</span><span>${Math.round((val || 0.5) * 100)}%</span></div>
      <div class="meter-track"><div class="meter-fill" style="width:${Math.max(8, Math.round((val || 0.5) * 100))}%;background:${color}"></div></div>
    </div>
  `;

  const layeringHtml = recs.length === 0 ? `
    <div class="card muted">${t('Add at least 2 perfumes to unlock smart layering recommendations.', 'ضيفي عطرين على الأقل عشان تظهرلك اقتراحات اللايرنج الذكية.')}</div>
  ` : recs.map(r => {
    const partner = r.firstSpray.id === p.id ? r.secondSpray : r.firstSpray;
    return `
      <div class="card">
        <div class="between" style="align-items:flex-start">
          <div class="row" style="cursor:pointer" data-open-perfume="${partner.id}">
            <div class="bottle-wrap" style="width:52px;height:66px;margin:0;${bottleBgStyle(partner)}">
              ${bottleSvg(partner, 40)}
            </div>
            <div>
              <div class="card-brand">${esc(partner.brand)}</div>
              <div style="font-family:var(--font-display);font-weight:700;font-size:15px">${esc(partner.name)}</div>
              <div style="font-size:11px;font-weight:700;color:var(--rose)">${esc(state.isArabic ? r.harmonyTagAr : r.harmonyTagEn)}</div>
            </div>
          </div>
          <div class="match-badge">${r.score}%<div style="font-size:9px;font-weight:600">${t('Match', 'توافق')}</div></div>
        </div>
        <p style="font-size:12px;line-height:1.5;margin-top:10px">${esc(state.isArabic ? r.reasonAr : r.reasonEn)}</p>
        <div class="spray-box">
          <strong>${t('Spray Order', 'ترتيب الرش')}:</strong> 1️⃣ ${esc(r.firstSpray.name)} → 2️⃣ ${esc(r.secondSpray.name)}<br/>
          <span class="muted">${esc(state.isArabic ? r.sprayTipAr : r.sprayTipEn)}</span>
        </div>
        <div class="between">
          <span class="muted">✨ ${esc(state.isArabic ? r.occAr : r.occEn)}</span>
          <button class="btn btn-outline btn-sm" data-save-combo="${r.firstSpray.id}|${r.secondSpray.id}|${esc(state.isArabic ? r.occAr : r.occEn)}">
            🔖 ${t('Save & Rate', 'حفظ وتقييم')}
          </button>
        </div>
      </div>
    `;
  }).join('');

  return `
    <header class="app-header">
      <button class="icon-btn" id="btnBackDetail">${state.isArabic ? '→' : '←'}</button>
      <div style="font-weight:700;font-size:14px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;max-width:170px">${esc(p.brand)}</div>
      <div class="header-actions">
        <button class="icon-btn" id="btnDetailFav">${p.isFavorite ? '♥' : '♡'}</button>
        <button class="icon-btn" id="btnDetailEdit">✏️</button>
        <button class="icon-btn" id="btnDetailDelete">🗑️</button>
      </div>
    </header>
    <main class="screen-body" style="padding-bottom:32px">
      <div class="card">
        <div class="row" style="align-items:flex-start;gap:14px">
          <label class="bottle-wrap" style="width:106px;height:142px;margin:0;cursor:pointer;flex-shrink:0;${bottleBgStyle(p)}" title="${t('Tap to upload bottle photo', 'اضغطي لرفع صورة الإزازة')}">
            ${bottleSvg(p, 84)}
            <input type="file" accept="image/*" id="detailPhotoInput" style="display:none" />
            <span style="position:absolute;bottom:6px;inset-inline-end:6px;background:var(--surface);border-radius:50%;width:24px;height:24px;display:flex;align-items:center;justify-content:center;font-size:12px">📷</span>
          </label>
          <div style="flex:1;min-width:0">
            <div class="card-brand">${esc(p.brand)}</div>
            <div style="font-family:var(--font-display);font-size:21px;font-weight:700;margin:3px 0 8px">${esc(p.name)}</div>
            <span class="pill" style="background:rgba(184,146,74,0.16);color:var(--gold)">${esc(p.concentration)}</span>
            <div class="card-tags" style="margin-top:10px">
              ${cats.map(c => `<span class="pill" style="background:${c.color}22;color:${c.color}">${c.icon} ${esc(state.isArabic ? c.nameAr : c.nameEn)}</span>`).join('')}
            </div>
          </div>
        </div>
      </div>

      <a class="btn btn-outline btn-full" href="${esc(fragUrl)}" target="_blank" rel="noopener" style="text-decoration:none;margin-bottom:8px">
        ↗ ${t('View on Fragrantica', 'عرض على فراغرانتيكا')}
      </a>

      ${accords.length ? `
        <div class="section-title">${t('Main Accords', 'الأكوردز الرئيسية')}</div>
        <div class="card">${accordHtml}</div>
      ` : ''}

      <div class="section-title">${t('Fragrance Pyramid', 'هرم النوتس')}</div>
      <div class="section-sub">${t('Tap any note to find similar scents in your wardrobe', 'اضغطي على أي نوتة عشان تلاقي عطور فيها نفس النوتة')}</div>
      ${renderTier(t('Top Notes', 'النوتس العليا'), '☀️', p.topNotes, '#D9A441')}
      ${renderTier(t('Heart Notes', 'نوتس القلب'), '🌸', p.heartNotes, '#C56C7E')}
      ${renderTier(t('Base Notes', 'نوتس القاعدة'), '🪵', p.baseNotes, '#8A5E3B')}

      <div class="section-title">${t('Season & Time of Day', 'الموسم والوقت المناسب')}</div>
      <div class="card">
        <div class="meter-grid">
          ${meter('🌿 ' + t('Spring', 'الربيع'), p.seasons?.spring, '#7EA874')}
          ${meter('☀️ ' + t('Summer', 'الصيف'), p.seasons?.summer, '#E5A93C')}
          ${meter('🍂 ' + t('Fall', 'الخريف'), p.seasons?.fall, '#C9733B')}
          ${meter('❄️ ' + t('Winter', 'الشتاء'), p.seasons?.winter, '#6B8EB8')}
          ${meter('🌤️ ' + t('Day', 'نهار'), p.dayScore, '#D9A441')}
          ${meter('🌙 ' + t('Night', 'ليل'), p.nightScore, '#7B679E')}
        </div>
      </div>

      <div class="section-title">${t('Performance', 'الأداء والثبات')}</div>
      <div class="card">
        <div style="margin-bottom:10px">
          <div class="meter-head"><span>${t('Longevity', 'الثبات')}</span><span>${(p.longevity || 3.5).toFixed(1)} / 5</span></div>
          <div class="meter-track"><div class="meter-fill" style="width:${((p.longevity || 3.5) / 5) * 100}%;background:var(--gold)"></div></div>
        </div>
        <div>
          <div class="meter-head"><span>${t('Sillage', 'الفوحان')}</span><span>${(p.sillage || 3.0).toFixed(1)} / 5</span></div>
          <div class="meter-track"><div class="meter-fill" style="width:${((p.sillage || 3.0) / 5) * 100}%;background:var(--rose)"></div></div>
        </div>
      </div>

      <div class="section-title">${t('Layering Matches From Your Wardrobe', 'اقتراحات اللايرنج من مجموعتك')}</div>
      <div class="section-sub">${t('Smart pairings based on your collection’s notes & accords', 'كومبوهات ذكية محسوبة من النوتس والأكوردز بتاعة عطورك')}</div>
      ${layeringHtml}
    </main>
  `;
}

function renderCategories() {
  const items = state.categories.map(c => {
    const count = state.perfumes.filter(p => (p.categoryIds || []).includes(c.id)).length;
    return `
      <div class="card" style="cursor:pointer" data-open-cat="${c.id}">
        <div class="between">
          <div class="row">
            <div style="width:46px;height:46px;border-radius:14px;background:${c.color}24;display:flex;align-items:center;justify-content:center;font-size:20px;flex-shrink:0">${c.icon}</div>
            <div>
              <div style="font-weight:700;font-size:15px">${esc(state.isArabic ? c.nameAr : c.nameEn)}</div>
              <div class="muted" style="margin-top:2px">${esc(state.isArabic ? c.descAr : c.descEn)}</div>
            </div>
          </div>
          <div style="display:flex;flex-direction:column;align-items:flex-end;gap:6px">
            <span class="pill" style="background:${c.color}22;color:${c.color}">${count} ${t('scents', 'عطر')}</span>
            <button class="icon-btn" style="height:26px;min-width:26px;font-size:11px" data-del-cat="${c.id}" title="${t('Delete', 'حذف')}">🗑️</button>
          </div>
        </div>
      </div>
    `;
  }).join('');

  return `
    <div class="between" style="margin-bottom:14px">
      <div>
        <div style="font-family:var(--font-display);font-size:20px;font-weight:700">${t('Occasion Categories', 'كاتيجوريز المناسبات')}</div>
        <div class="muted">${t('Work, Evening, Daily, Events & Seasons', 'شغل، سهرة، يومي، مناسبات، ومواسم')}</div>
      </div>
      <button class="btn btn-gold btn-sm" id="btnNewCategory">＋ ${t('New', 'جديد')}</button>
    </div>
    ${items}
  `;
}

function renderLayeringStudio() {
  const topPairs = discoverTopPairs(state.perfumes, 12);
  let content = '';

  if (ui.layeringSubtab === 'discover') {
    content = topPairs.length === 0
      ? `<div class="card muted">${t('Add at least 2 perfumes to discover smart combos.', 'ضيفي عطرين على الأقل لاكتشاف الكومبوهات.')}</div>`
      : topPairs.map(r => `
        <div class="card">
          <div class="between" style="align-items:flex-start">
            <div>
              <div style="font-size:11px;font-weight:700;color:var(--rose)">${esc(state.isArabic ? r.harmonyTagAr : r.harmonyTagEn)}</div>
              <div style="font-family:var(--font-display);font-size:16px;font-weight:700;margin:2px 0">${esc(r.firstSpray.name)} + ${esc(r.secondSpray.name)}</div>
              <div class="muted">✨ ${esc(state.isArabic ? r.occAr : r.occEn)}</div>
            </div>
            <div class="match-badge">${r.score}%</div>
          </div>
          <p style="font-size:12px;line-height:1.45;margin:10px 0">${esc(state.isArabic ? r.reasonAr : r.reasonEn)}</p>
          <div class="spray-box">1️⃣ ${esc(r.firstSpray.name)} → 2️⃣ ${esc(r.secondSpray.name)}</div>
          <div style="text-align:end">
            <button class="btn btn-outline btn-sm" data-save-combo="${r.firstSpray.id}|${r.secondSpray.id}|${esc(state.isArabic ? r.occAr : r.occEn)}">
              🔖 ${t('Save & Rate Combo', 'حفظ وتقييم الكومبو')}
            </button>
          </div>
        </div>
      `).join('');
  } else {
    const savedHtml = state.savedCombos.length === 0
      ? `<div class="card" style="text-align:center;padding:28px"><div style="font-size:28px;margin-bottom:6px">🔖</div><div style="font-weight:700">${t('No saved combos yet', 'لسه محفظتيش أي كومبو')}</div><div class="muted" style="margin-top:4px">${t('Save any suggested pairing or log your own experiment.', 'احفظي أي كومبو مقترح أو سجلي تجربتك الخاصة.')}</div></div>`
      : state.savedCombos.map(c => {
          const p1 = state.perfumes.find(x => x.id === c.baseId);
          const p2 = state.perfumes.find(x => x.id === c.topId);
          if (!p1 || !p2) return '';
          return `
            <div class="card">
              <div class="between">
                <div>
                  <div style="font-weight:700;font-size:14px">1️⃣ ${esc(p1.name)}</div>
                  <div style="font-weight:700;font-size:14px">2️⃣ ${esc(p2.name)}</div>
                  <div class="stars">${'★'.repeat(c.rating)}${'☆'.repeat(5 - c.rating)}</div>
                </div>
                <button class="icon-btn" data-del-combo="${c.id}">🗑️</button>
              </div>
              ${c.occasion ? `<div style="font-size:12px;color:var(--gold);font-weight:700;margin-top:6px">✨ ${esc(c.occasion)}</div>` : ''}
              ${c.note ? `<div class="muted" style="margin-top:4px">${esc(c.note)}</div>` : ''}
            </div>
          `;
        }).join('');

    content = `
      ${state.perfumes.length >= 2 ? `<button class="btn btn-outline btn-full" id="btnLogCustomCombo" style="margin-bottom:12px">＋ ${t('Create Custom Combo', 'تسجيل كومبو جديد')}</button>` : ''}
      ${savedHtml}
    `;
  }

  return `
    <div class="subtabs">
      <button class="subtab ${ui.layeringSubtab === 'discover' ? 'active' : ''}" data-subtab="discover">${t('Smart Discover', 'اقتراحات ذكية')}</button>
      <button class="subtab ${ui.layeringSubtab === 'saved' ? 'active' : ''}" data-subtab="saved">${t('My Saved', 'المحفوظة')} (${state.savedCombos.length})</button>
    </div>
    ${content}
  `;
}

function renderPickForMe() {
  const singleList = [...state.perfumes].sort((a, b) => {
    const score = p => {
      let s = (ui.pickCatId && (p.categoryIds || []).includes(ui.pickCatId)) ? 50 : 0;
      if (ui.pickWeather === 'warm') s += (p.seasons?.summer || 0.5) * 35;
      else if (ui.pickWeather === 'cool') s += (p.seasons?.winter || 0.5) * 35;
      else s += ((p.seasons?.spring || 0.5) + (p.seasons?.fall || 0.5)) * 20;
      if (p.isFavorite) s += 8;
      return s;
    };
    return score(b) - score(a);
  });

  const comboList = discoverTopPairs(state.perfumes, 20).sort((a, b) => {
    const score = r => {
      let s = r.score;
      if (ui.pickCatId) {
        if ((r.firstSpray.categoryIds || []).includes(ui.pickCatId)) s += 18;
        if ((r.secondSpray.categoryIds || []).includes(ui.pickCatId)) s += 18;
      }
      if (ui.pickWeather === 'warm') s += (((r.firstSpray.seasons?.summer || 0.5) + (r.secondSpray.seasons?.summer || 0.5)) / 2) * 20;
      if (ui.pickWeather === 'cool') s += (((r.firstSpray.seasons?.winter || 0.5) + (r.secondSpray.seasons?.winter || 0.5)) / 2) * 20;
      return s;
    };
    return score(b) - score(a);
  });

  let resultHtml = '';
  if (ui.pickRevealed) {
    if (!ui.pickCombo && singleList.length) {
      const p = singleList[ui.pickIndex % singleList.length];
      resultHtml = `
        <div class="card" style="margin-top:16px;cursor:pointer" data-open-perfume="${p.id}">
          <div class="row" style="gap:14px">
            <div class="bottle-wrap" style="width:82px;height:110px;margin:0;flex-shrink:0;${bottleBgStyle(p)}">${bottleSvg(p, 66)}</div>
            <div>
              <div class="card-brand">${esc(p.brand)}</div>
              <div style="font-family:var(--font-display);font-size:19px;font-weight:700;margin:3px 0">${esc(p.name)}</div>
              <div class="muted">${esc(p.accords?.[0]?.name || 'Woody')} • ${esc(p.concentration)}</div>
              <div style="font-size:11.5px;margin-top:6px;font-weight:600">${esc(getAllNotes(p).slice(0, 4).join(' · '))}</div>
            </div>
          </div>
        </div>
      `;
    } else if (ui.pickCombo && comboList.length) {
      const r = comboList[ui.pickIndex % comboList.length];
      resultHtml = `
        <div class="card" style="margin-top:16px">
          <div class="between">
            <span style="color:var(--gold);font-weight:800;font-size:12px">${esc(state.isArabic ? r.harmonyTagAr : r.harmonyTagEn)}</span>
            <span class="match-badge">${r.score}%</span>
          </div>
          <div style="font-family:var(--font-display);font-size:17px;font-weight:700;margin:10px 0">
            1️⃣ ${esc(r.firstSpray.name)} + 2️⃣ ${esc(r.secondSpray.name)}
          </div>
          <p style="font-size:12px;line-height:1.5">${esc(state.isArabic ? r.reasonAr : r.reasonEn)}</p>
          <div class="spray-box">${esc(state.isArabic ? r.sprayTipAr : r.sprayTipEn)}</div>
          <button class="btn btn-outline btn-sm" data-save-combo="${r.firstSpray.id}|${r.secondSpray.id}|${esc(state.isArabic ? r.occAr : r.occEn)}">🔖 ${t('Save Combo', 'حفظ الكومبو')}</button>
        </div>
      `;
    }
  }

  return `
    <div style="font-family:var(--font-display);font-size:21px;font-weight:700">${t('Pick For Me Today', 'اختارلي عطر النهاردة')}</div>
    <div class="muted" style="margin-bottom:16px">${t('Tell me your plans and I will curate the perfect scent from your wardrobe', 'قوليلي رايحة فين والجو إيه وهختارلك أنسب عطر أو كومبو')}</div>

    <div class="field">
      <label>${t('1. What is the occasion?', '١. إيه المناسبة النهاردة؟')}</label>
      <div class="chips-row" style="flex-wrap:wrap;overflow:visible">
        <button class="chip ${!ui.pickCatId ? 'active' : ''}" data-pick-cat="ALL">${t('Any', 'أي مناسبة')}</button>
        ${state.categories.map(c => `<button class="chip ${ui.pickCatId === c.id ? 'active' : ''}" data-pick-cat="${c.id}">${c.icon} ${esc(state.isArabic ? c.nameAr : c.nameEn)}</button>`).join('')}
      </div>
    </div>

    <div class="field">
      <label>${t('2. Weather / Season?', '٢. الجو أو الموسم إيه؟')}</label>
      <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px">
        <button class="subtab ${ui.pickWeather === 'warm' ? 'active' : ''}" data-pick-weather="warm">☀️ ${t('Warm', 'حر')}</button>
        <button class="subtab ${ui.pickWeather === 'mild' ? 'active' : ''}" data-pick-weather="mild">🌤️ ${t('Mild', 'معتدل')}</button>
        <button class="subtab ${ui.pickWeather === 'cool' ? 'active' : ''}" data-pick-weather="cool">❄️ ${t('Cool', 'برد')}</button>
      </div>
    </div>

    <div class="field">
      <label>${t('3. Single scent or layering combo?', '٣. عطر واحد ولا كومبو لايرنج؟')}</label>
      <div class="subtabs">
        <button class="subtab ${!ui.pickCombo ? 'active' : ''}" data-pick-style="single">🧴 ${t('Single Scent', 'عطر واحد')}</button>
        <button class="subtab ${ui.pickCombo ? 'active' : ''}" data-pick-style="combo">✨ ${t('Layering Combo', 'كومبو لايرنج')}</button>
      </div>
    </div>

    <button class="btn btn-primary btn-full" id="btnRevealPick">
      ${ui.pickRevealed ? '🔀 ' + t('Try Another Option', 'اقتراح تاني') : '✨ ' + t('Curate My Scent', 'رشحلي النهاردة')}
    </button>
    ${resultHtml}
  `;
}

// --- Add / Edit Perfume Screen ---
let draftPerfume = null;
let aiCandidates = [];

function openAddEdit(perfumeId) {
  aiCandidates = [];
  const existing = perfumeId === 'new' ? null : state.perfumes.find(p => p.id === perfumeId);
  draftPerfume = existing ? JSON.parse(JSON.stringify(existing)) : {
    id: 'p_' + Date.now(),
    name: '',
    brand: '',
    concentration: 'EDP',
    topNotes: [],
    heartNotes: [],
    baseNotes: [],
    accords: [{ name: 'Amber', intensity: 0.9 }, { name: 'Vanilla', intensity: 0.75 }],
    seasons: { spring: 0.6, summer: 0.5, fall: 0.7, winter: 0.6 },
    dayScore: 0.6,
    nightScore: 0.6,
    longevity: 3.8,
    sillage: 3.5,
    categoryIds: [],
    fragranticaUrl: '',
    imageData: null,
    isFavorite: false,
    notesMemo: '',
    isSample: false,
  };
  ui.editPerfumeId = perfumeId;
  render();
}

function renderAddEditScreen() {
  const isNew = ui.editPerfumeId === 'new';
  const d = draftPerfume;
  return `
    <header class="app-header">
      <button class="icon-btn" id="btnCancelEdit">${state.isArabic ? '→' : '←'}</button>
      <div style="font-weight:700;font-size:15px">${isNew ? t('Add New Perfume', 'إضافة عطر جديد') : t('Edit Perfume', 'تعديل العطر')}</div>
      <button class="btn btn-gold btn-sm" id="btnSavePerfumeTop">${t('Save', 'حفظ')}</button>
    </header>
    <main class="screen-body" style="padding-bottom:36px">
      ${isNew ? `
        <div class="card" style="background:rgba(184,146,74,0.09)">
          <div style="font-weight:700;font-size:13px;color:var(--gold);margin-bottom:8px">✨ ${t('AI Search (All Brands) or Scan Bottle Photo', 'بحث بالذكاء الاصطناعي (كل الشركات) أو تصوير الإزازة')}</div>
          <div class="row" style="gap:6px">
            <input class="input" id="quickFillInput" style="flex:1" placeholder="${t('Type ANY perfume name (e.g. Yara, Oud, Libre)...', 'اكتبي اسم أي عطر (مثلاً Yara أو Oud أو Libre)...')}" />
            <button type="button" class="btn btn-gold btn-sm" id="btnAiAutofill" style="white-space:nowrap">✨ AI</button>
          </div>
          <div class="row" style="margin-top:8px;gap:6px">
            <button type="button" class="btn btn-outline btn-sm" id="btnImportUrl" style="flex:1">
              🔗 ${t('Import URL', 'استيراد من لينك')}
            </button>
            <button type="button" class="btn btn-outline btn-sm" id="btnSmartPaste" style="flex:1">
              📋 ${t('Smart Paste', 'لصق صفحة العطر')}
            </button>
          </div>
          <div style="margin-top:6px">
            <label class="btn btn-outline btn-full btn-sm" id="lblScanBottle" style="cursor:pointer">
              📷 ${t('Scan Bottle Photo (AI Vision)', 'تصوير الإزازة (AI Vision)')}
              <input type="file" accept="image/*" capture="environment" id="inpScanBottle" style="display:none" />
            </label>
          </div>
          <div class="muted" id="aiStatusText" style="margin-top:6px;font-size:11px">
            ${t('If a name exists across multiple brands/flankers, all matches will appear below to choose from.', 'لو اسم العطر متكرر في كذا شركة أو إصدار، هيظهرلك كل الأنواع تحت تختاري منها.')}
          </div>
          <div id="quickFillResults" style="margin-top:6px"></div>
          ${aiCandidates.length ? `
            <div style="margin-top:10px;border-top:1px solid var(--border);padding-top:8px">
              <div style="font-size:11.5px;font-weight:800;color:var(--gold);margin-bottom:6px">
                ${t(`Found ${aiCandidates.length} matching perfumes — tap the one you own:`, `تم العثور على ${aiCandidates.length} نتائج — اختاري العطر اللي عندك:`)}
              </div>
              ${aiCandidates.map((m, i) => `
                <div class="quick-match-item" data-ai-pick="${i}" style="padding:9px 6px">
                  <div style="flex:1;min-width:0">
                    <div style="font-weight:700;font-size:13px">${esc(m.name)}</div>
                    <div class="muted">${esc(m.brand)} • ${esc(m.concentration)}</div>
                    <div style="margin-top:4px;display:flex;gap:4px;flex-wrap:wrap">
                      ${(m.accords || []).slice(0, 2).map(a => `<span class="pill" style="background:${getAccordColor(a.name)}24;color:${getAccordColor(a.name)}">${esc(a.name)}</span>`).join('')}
                    </div>
                  </div>
                  <span style="color:var(--gold);font-weight:800;font-size:12px">${t('Select', 'اختيار')} →</span>
                </div>
              `).join('')}
            </div>
          ` : ''}
        </div>
      ` : ''}

      <div class="field">
        <label>${t('Perfume Name *', 'اسم العطر *')}</label>
        <input class="input" id="inpName" value="${esc(d.name)}" placeholder="e.g. Libre Intense" />
      </div>
      <div class="field">
        <label>${t('Brand / House *', 'البراند / الدار *')}</label>
        <input class="input" id="inpBrand" value="${esc(d.brand)}" placeholder="e.g. Yves Saint Laurent" />
      </div>
      <div class="field">
        <label>${t('Concentration', 'التركيز')}</label>
        <select id="inpConc">
          ${CONCENTRATIONS.map(c => `<option value="${c}" ${d.concentration === c ? 'selected' : ''}>${c}</option>`).join('')}
        </select>
      </div>
      <div class="field">
        <label>${t('Fragrantica URL (optional)', 'لينك فراغرانتيكا (اختياري)')}</label>
        <input class="input" id="inpUrl" value="${esc(d.fragranticaUrl)}" placeholder="https://www.fragrantica.com/..." />
      </div>
      <div class="field">
        <label>${t('Bottle Photo (optional)', 'صورة الإزازة (اختياري)')}</label>
        <div class="row">
          <label class="btn btn-outline btn-sm" style="cursor:pointer">
            📷 ${t('Upload Photo', 'رفع صورة')}
            <input type="file" accept="image/*" id="inpPhoto" style="display:none" />
          </label>
          ${d.imageData ? `<button class="btn btn-outline btn-sm" id="btnRemoveDraftPhoto">✕ ${t('Use Bottle Art', 'رسم الإزازة')}</button>` : ''}
        </div>
      </div>

      <div class="field">
        <label>${t('Occasion Categories', 'تصنيفات المناسبات')}</label>
        <div class="chips-row" style="flex-wrap:wrap;overflow:visible">
          ${state.categories.map(c => `
            <button type="button" class="chip ${(d.categoryIds || []).includes(c.id) ? 'active' : ''}" data-draft-cat="${c.id}">
              ${c.icon} ${esc(state.isArabic ? c.nameAr : c.nameEn)}
            </button>
          `).join('')}
        </div>
      </div>

      <div class="field">
        <label>☀️ ${t('Top Notes (comma separated)', 'النوتس العليا (افصلي بفاصلة)')}</label>
        <input class="input" id="inpTop" value="${esc((d.topNotes || []).join(', '))}" placeholder="Bergamot, Saffron, Pear" />
      </div>
      <div class="field">
        <label>🌸 ${t('Heart Notes (comma separated)', 'نوتس القلب (افصلي بفاصلة)')}</label>
        <input class="input" id="inpHeart" value="${esc((d.heartNotes || []).join(', '))}" placeholder="Turkish Rose, Jasmine, Lavender" />
      </div>
      <div class="field">
        <label>🪵 ${t('Base Notes (comma separated)', 'نوتس القاعدة (افصلي بفاصلة)')}</label>
        <input class="input" id="inpBase" value="${esc((d.baseNotes || []).join(', '))}" placeholder="Vanilla, Amber, Sandalwood, Musk" />
      </div>

      <div class="field">
        <label>${t('Main Accords', 'الأكوردز الرئيسية')}</label>
        <div class="note-chips" style="margin-bottom:8px">
          ${(d.accords || []).map((a, idx) => `
            <span class="pill" style="background:${getAccordColor(a.name)}28;color:${getAccordColor(a.name)};display:inline-flex;align-items:center;gap:5px;padding:5px 10px">
              ${esc(a.name)} (${Math.round(a.intensity * 100)}%)
              <b style="cursor:pointer" data-del-accord="${idx}">✕</b>
            </span>
          `).join('')}
        </div>
        <div class="row">
          <select id="selNewAccord" style="flex:1">
            ${COMMON_ACCORDS.map(a => `<option value="${a}">${a}</option>`).join('')}
          </select>
          <button type="button" class="btn btn-outline btn-sm" id="btnAddAccord">＋ ${t('Add', 'إضافة')}</button>
        </div>
      </div>

      <div class="card">
        <div class="field">
          <label>${t('Longevity', 'الثبات')}: <span id="lblLong">${d.longevity.toFixed(1)}</span> / 5</label>
          <input type="range" min="1" max="5" step="0.1" id="rngLong" value="${d.longevity}" style="width:100%" />
        </div>
        <div class="field" style="margin-bottom:0">
          <label>${t('Sillage', 'الفوحان')}: <span id="lblSill">${d.sillage.toFixed(1)}</span> / 5</label>
          <input type="range" min="1" max="5" step="0.1" id="rngSill" value="${d.sillage}" style="width:100%" />
        </div>
      </div>

      <button class="btn btn-primary btn-full" id="btnSavePerfumeBottom">✓ ${t('Save Perfume', 'حفظ العطر')}</button>
    </main>
  `;
}

// --- Modals ---
function openModal(html) {
  document.getElementById('modalSheet').innerHTML = html;
  document.getElementById('modalBackdrop').classList.remove('hidden');
}

function closeModal() {
  document.getElementById('modalBackdrop').classList.add('hidden');
}

document.getElementById('modalBackdrop').addEventListener('click', e => {
  if (e.target.id === 'modalBackdrop') closeModal();
});

function openSaveComboModal(baseId, topId, defaultOcc = '') {
  const p1 = state.perfumes.find(x => x.id === baseId);
  const p2 = state.perfumes.find(x => x.id === topId);
  if (!p1 || !p2) return;
  let rating = 5;

  openModal(`
    <div style="font-family:var(--font-display);font-size:19px;font-weight:700;margin-bottom:10px">${t('Save & Rate Combo', 'حفظ وتقييم الكومبو')}</div>
    <div class="spray-box">1️⃣ ${esc(p1.name)}  +  2️⃣ ${esc(p2.name)}</div>
    <div class="field">
      <label>${t('Your Rating', 'تقييمك')}</label>
      <div id="starPicker" style="font-size:26px;color:var(--gold);cursor:pointer;letter-spacing:4px">★★★★★</div>
    </div>
    <div class="field">
      <label>${t('Best Occasion', 'أفضل مناسبة')}</label>
      <input class="input" id="comboOcc" value="${esc(defaultOcc)}" />
    </div>
    <div class="field">
      <label>${t('Personal Notes', 'ملاحظاتك الشخصية')}</label>
      <textarea id="comboNote" rows="2" placeholder="${t('How did it smell?', 'كان ريحته إيه؟ الثبات، الإطراءات...')}"></textarea>
    </div>
    <div class="row">
      <button class="btn btn-outline" style="flex:1" id="btnCloseModal">${t('Cancel', 'إلغاء')}</button>
      <button class="btn btn-gold" style="flex:1" id="btnConfirmCombo">${t('Save', 'حفظ')}</button>
    </div>
  `);

  const starEl = document.getElementById('starPicker');
  const drawStars = () => {
    starEl.innerHTML = [1, 2, 3, 4, 5].map(s => `<span data-star="${s}">${s <= rating ? '★' : '☆'}</span>`).join('');
    starEl.querySelectorAll('[data-star]').forEach(el => {
      el.onclick = () => { rating = Number(el.dataset.star); drawStars(); };
    });
  };
  drawStars();
  document.getElementById('btnCloseModal').onclick = closeModal;
  document.getElementById('btnConfirmCombo').onclick = () => {
    state.savedCombos.unshift({
      id: 'cb_' + Date.now(),
      baseId,
      topId,
      rating,
      occasion: document.getElementById('comboOcc').value.trim(),
      note: document.getElementById('comboNote').value.trim(),
    });
    saveState();
    closeModal();
    showToast(t('Combo saved to Layering Studio!', 'تم حفظ الكومبو في استوديو اللايرنج!'));
    render();
  };
}

function openCustomComboModal() {
  if (state.perfumes.length < 2) return;
  openModal(`
    <div style="font-family:var(--font-display);font-size:19px;font-weight:700;margin-bottom:12px">${t('Create Custom Combo', 'تسجيل كومبو جديد')}</div>
    <div class="field">
      <label>1️⃣ ${t('First Spray (Base)', 'العطر الأول (القاعدة)')}</label>
      <select id="selBase">${state.perfumes.map(p => `<option value="${p.id}">${esc(p.name)} — ${esc(p.brand)}</option>`).join('')}</select>
    </div>
    <div class="field">
      <label>2️⃣ ${t('Second Spray (Top)', 'العطر التاني (فوقه)')}</label>
      <select id="selTop">${state.perfumes.map((p, i) => `<option value="${p.id}" ${i === 1 ? 'selected' : ''}>${esc(p.name)} — ${esc(p.brand)}</option>`).join('')}</select>
    </div>
    <div class="row">
      <button class="btn btn-outline" style="flex:1" id="btnCloseModal">${t('Cancel', 'إلغاء')}</button>
      <button class="btn btn-gold" style="flex:1" id="btnNextCombo">${t('Continue', 'التالي')}</button>
    </div>
  `);
  document.getElementById('btnCloseModal').onclick = closeModal;
  document.getElementById('btnNextCombo').onclick = () => {
    const b = document.getElementById('selBase').value;
    const tp = document.getElementById('selTop').value;
    if (b === tp) return showToast(t('Pick two different perfumes', 'اختاري عطرين مختلفين'));
    openSaveComboModal(b, tp, '');
  };
}

function openNewCategoryModal() {
  openModal(`
    <div style="font-family:var(--font-display);font-size:19px;font-weight:700;margin-bottom:12px">${t('New Occasion Category', 'كاتيجوري مناسبة جديد')}</div>
    <div class="field"><label>${t('Name (English)', 'الاسم (إنجليزي)')}</label><input class="input" id="catEn" placeholder="e.g. Date Night" /></div>
    <div class="field"><label>${t('Name (Arabic)', 'الاسم (عربي)')}</label><input class="input" id="catAr" placeholder="مثلاً: خروجة رومانسية" /></div>
    <div class="field"><label>${t('Description', 'وصف مختصر')}</label><input class="input" id="catDesc" /></div>
    <div class="row">
      <button class="btn btn-outline" style="flex:1" id="btnCloseModal">${t('Cancel', 'إلغاء')}</button>
      <button class="btn btn-gold" style="flex:1" id="btnSaveCat">${t('Save', 'حفظ')}</button>
    </div>
  `);
  document.getElementById('btnCloseModal').onclick = closeModal;
  document.getElementById('btnSaveCat').onclick = () => {
    const en = document.getElementById('catEn').value.trim();
    const ar = document.getElementById('catAr').value.trim();
    if (!en && !ar) return;
    state.categories.push({
      id: 'cat_' + Date.now(),
      nameEn: en || ar,
      nameAr: ar || en,
      descEn: document.getElementById('catDesc').value.trim(),
      descAr: document.getElementById('catDesc').value.trim(),
      icon: '✨',
      color: '#B8924A',
    });
    saveState();
    closeModal();
    render();
  };
}

function openSettingsModal() {
  const hasSamples = state.perfumes.some(p => p.isSample);
  openModal(`
    <div style="font-family:var(--font-display);font-size:20px;font-weight:700;margin-bottom:14px">${t('Settings', 'الإعدادات')}</div>
    <div class="field">
      <label>${t('Language', 'اللغة')}</label>
      <div class="subtabs">
        <button class="subtab ${!state.isArabic ? 'active' : ''}" id="setEn">English (LTR)</button>
        <button class="subtab ${state.isArabic ? 'active' : ''}" id="setAr">العربية (RTL)</button>
      </div>
    </div>
    <div class="field">
      <label>${t('Appearance', 'المظهر')}</label>
      <div class="subtabs">
        <button class="subtab ${!state.isDark ? 'active' : ''}" id="setLight">☀️ ${t('Warm Light', 'فاتح دافي')}</button>
        <button class="subtab ${state.isDark ? 'active' : ''}" id="setDark">🌙 ${t('Obsidian Dark', 'داكن فخم')}</button>
      </div>
    </div>
    <div class="field">
      <label>✨ ${t('Gemini API Key (for AI Auto-Fill)', 'مفتاح Gemini API (للتعبئة بالذكاء الاصطناعي)')}</label>
      <input class="input" type="password" id="setApiKey" value="${esc(state.geminiApiKey || '')}" placeholder="AIza..." />
      <div class="muted" style="margin-top:4px;font-size:11px">
        <a href="https://aistudio.google.com/apikey" target="_blank" rel="noopener" style="color:var(--gold)">
          ${t('Get a free Gemini API key ↗', 'احصلي على مفتاح Gemini مجاناً ↗')}
        </a>
      </div>
    </div>
    <div class="field">
      <label>📦 ${t('JSON Import & Export (Backup / Bulk Add)', 'استيراد وتصدير ملف JSON (نسخة احتياطية / إضافة لستة كاملة)')}</label>
      <div class="row" style="gap:8px;margin-bottom:6px">
        <label class="btn btn-gold btn-sm" style="flex:1;cursor:pointer">
          📥 ${t('Import JSON', 'استيراد JSON')}
          <input type="file" accept=".json,application/json" id="inpImportJson" style="display:none" />
        </label>
        <button class="btn btn-outline btn-sm" style="flex:1" id="btnExportJson">
          📤 ${t('Export JSON', 'تصدير JSON')}
        </button>
      </div>
      <div class="muted" style="font-size:11px">
        ${t('Import a full Sillage backup or any JSON array of perfumes to add them all in 1 click!', 'استوردي ملف عطورك أو أي لستة JSON وهتتضاف كلها بضغطة واحدة!')}
      </div>
    </div>
    <div class="field">
      <label>${t('Starter Sample Perfumes', 'العطور التجريبية')}</label>
      <button class="btn btn-outline btn-full" id="btnToggleSamples">
        ${hasSamples ? '🧹 ' + t('Clear Sample Perfumes', 'مسح العطور التجريبية') : '↺ ' + t('Restore Sample Perfumes', 'استعادة العطور التجريبية')}
      </button>
    </div>
    <button class="btn btn-primary btn-full" id="btnCloseModal">${t('Done', 'تم')}</button>
  `);
  document.getElementById('setEn').onclick = () => { state.isArabic = false; saveState(); closeModal(); render(); };
  document.getElementById('setAr').onclick = () => { state.isArabic = true; saveState(); closeModal(); render(); };
  document.getElementById('setLight').onclick = () => { state.isDark = false; saveState(); closeModal(); render(); };
  document.getElementById('setDark').onclick = () => { state.isDark = true; saveState(); closeModal(); render(); };
  document.getElementById('btnExportJson').onclick = () => {
    const payload = {
      app: 'Scentora Perfume Wardrobe',
      exportedAt: new Date().toISOString(),
      perfumes: state.perfumes,
      categories: state.categories,
      savedCombos: state.savedCombos,
    };
    const blob = new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `scentora-wardrobe-${new Date().toISOString().slice(0, 10)}.json`;
    a.click();
    URL.revokeObjectURL(url);
    showToast(t('Wardrobe exported as JSON!', 'تم تصدير خزانتك كملف JSON!'));
  };

  document.getElementById('inpImportJson').onchange = e => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      try {
        const parsed = JSON.parse(reader.result);
        const importedPerfumes = Array.isArray(parsed)
          ? parsed
          : (Array.isArray(parsed.perfumes) ? parsed.perfumes : []);
        const importedCats = Array.isArray(parsed.categories) ? parsed.categories : [];
        const importedCombos = Array.isArray(parsed.savedCombos) ? parsed.savedCombos : [];

        if (!importedPerfumes.length && !importedCats.length && !importedCombos.length) {
          showToast(t('No perfumes found in this JSON file.', 'مفيش عطور في ملف الـ JSON ده.'));
          return;
        }

        const existingCatIds = new Set(state.categories.map(c => c.id));
        importedCats.forEach(c => {
          if (c.id && !existingCatIds.has(c.id)) {
            state.categories.push(c);
            existingCatIds.add(c.id);
          }
        });

        let addedCount = 0;
        const existingKeys = new Set(
          state.perfumes.map(p => `${(p.brand || '').toLowerCase()}::${(p.name || '').toLowerCase()}`)
        );
        importedPerfumes.forEach((raw, idx) => {
          if (!raw || !raw.name) return;
          const key = `${(raw.brand || '').toLowerCase()}::${(raw.name || '').toLowerCase()}`;
          if (existingKeys.has(key)) return;
          existingKeys.add(key);
          const normalized = {
            id: raw.id || `imp_${Date.now()}_${idx}`,
            name: String(raw.name).trim(),
            brand: String(raw.brand || '').trim(),
            concentration: raw.concentration || 'EDP',
            topNotes: Array.isArray(raw.topNotes) ? raw.topNotes : [],
            heartNotes: Array.isArray(raw.heartNotes) ? raw.heartNotes : [],
            baseNotes: Array.isArray(raw.baseNotes) ? raw.baseNotes : [],
            accords: Array.isArray(raw.accords) && raw.accords.length
              ? raw.accords
              : [{ name: 'Amber', intensity: 0.85 }],
            seasons: raw.seasons || { spring: 0.6, summer: 0.5, fall: 0.7, winter: 0.6 },
            dayScore: typeof raw.dayScore === 'number' ? raw.dayScore : 0.6,
            nightScore: typeof raw.nightScore === 'number' ? raw.nightScore : 0.6,
            longevity: typeof raw.longevity === 'number' ? raw.longevity : 3.8,
            sillage: typeof raw.sillage === 'number' ? raw.sillage : 3.5,
            categoryIds: Array.isArray(raw.categoryIds) ? raw.categoryIds : [],
            fragranticaUrl: raw.fragranticaUrl || '',
            imageData: raw.imageData || null,
            isFavorite: Boolean(raw.isFavorite),
            notesMemo: raw.notesMemo || '',
            isSample: false,
          };
          state.perfumes.unshift(normalized);
          addedCount++;
        });

        const existingComboIds = new Set(state.savedCombos.map(c => c.id));
        importedCombos.forEach(c => {
          if (c.id && !existingComboIds.has(c.id)) state.savedCombos.push(c);
        });

        saveState();
        closeModal();
        showToast(t(`Imported ${addedCount} perfume(s) from JSON!`, `تم استيراد ${addedCount} عطر من ملف الـ JSON!`));
        render();
      } catch (err) {
        showToast(t('Invalid JSON file: ', 'ملف JSON غير صالح: ') + err.message);
      }
    };
    reader.readAsText(file);
  };

  document.getElementById('btnToggleSamples').onclick = () => {
    if (hasSamples) {
      state.perfumes = state.perfumes.filter(p => !p.isSample);
      showToast(t('Sample perfumes cleared!', 'تم مسح العطور التجريبية!'));
    } else {
      const ids = new Set(state.perfumes.map(p => p.id));
      state.perfumes.push(...JSON.parse(JSON.stringify(SAMPLE_WARDROBE)).filter(s => !ids.has(s.id)));
      showToast(t('Sample perfumes restored!', 'تمت استعادة العطور التجريبية!'));
    }
    saveState();
    closeModal();
    render();
  };
  document.getElementById('btnCloseModal').onclick = () => {
    const keyEl = document.getElementById('setApiKey');
    if (keyEl) {
      state.geminiApiKey = keyEl.value.trim();
      saveState();
    }
    closeModal();
  };
}

function openApiKeyPromptModal(onSaved) {
  openModal(`
    <div style="font-family:var(--font-display);font-size:19px;font-weight:700;margin-bottom:8px">✨ ${t('Enable AI Auto-Fill', 'تفعيل التعبئة بالذكاء الاصطناعي')}</div>
    <p class="muted" style="margin-bottom:12px;line-height:1.5">
      ${t('Paste your free Google Gemini API key once so Sillage can look up Fragrantica notes, accords & seasons for any perfume in the world.', 'حطي مفتاح Google Gemini API المجاني مرة واحدة عشان الأبلكيشن يقدر يجيبلك نوتس وأكوردز ومواسم أي عطر في العالم تلقائياً.')}
    </p>
    <a class="btn btn-outline btn-full btn-sm" href="https://aistudio.google.com/apikey" target="_blank" rel="noopener" style="text-decoration:none;margin-bottom:12px">
      🔑 ${t('Get Free Gemini API Key (Google AI Studio) ↗', 'احصلي على مفتاح مجاني من Google AI Studio ↗')}
    </a>
    <div class="field">
      <label>Gemini API Key</label>
      <input class="input" type="password" id="promptApiKey" placeholder="AIza..." value="${esc(state.geminiApiKey || '')}" />
    </div>
    <div class="row">
      <button class="btn btn-outline" style="flex:1" id="btnCloseModal">${t('Cancel', 'إلغاء')}</button>
      <button class="btn btn-gold" style="flex:1" id="btnSaveApiKeyPrompt">${t('Save & Auto-Fill', 'حفظ وتعبئة')}</button>
    </div>
  `);
  document.getElementById('btnCloseModal').onclick = closeModal;
  document.getElementById('btnSaveApiKeyPrompt').onclick = () => {
    const k = document.getElementById('promptApiKey').value.trim();
    if (!k) return showToast(t('Please paste your API key', 'من فضلك حطي مفتاح الـ API'));
    state.geminiApiKey = k;
    saveState();
    closeModal();
    if (onSaved) onSaved();
  };
}

// --- Event Binding ---
function bindMainEvents() {
  document.getElementById('btnLang').onclick = () => { state.isArabic = !state.isArabic; saveState(); render(); };
  document.getElementById('btnTheme').onclick = () => { state.isDark = !state.isDark; saveState(); render(); };
  document.getElementById('btnSettings').onclick = openSettingsModal;

  const fab = document.getElementById('btnFab');
  if (fab) fab.onclick = () => openAddEdit('new');

  document.querySelectorAll('[data-tab]').forEach(btn => {
    btn.onclick = () => { ui.tab = btn.dataset.tab; render(); };
  });

  // Wardrobe
  const search = document.getElementById('wardrobeSearch');
  if (search) {
    search.oninput = e => {
      ui.searchQuery = e.target.value;
      render();
      const el = document.getElementById('wardrobeSearch');
      if (el) { el.focus(); el.setSelectionRange(el.value.length, el.value.length); }
    };
  }
  const clearNote = document.getElementById('btnClearNote');
  if (clearNote) clearNote.onclick = () => { ui.selectedNote = null; render(); };

  const favFilter = document.getElementById('btnFavFilter');
  if (favFilter) favFilter.onclick = () => { ui.favoritesOnly = !ui.favoritesOnly; render(); };

  document.querySelectorAll('[data-cat-filter]').forEach(btn => {
    btn.onclick = () => {
      const id = btn.dataset.catFilter;
      if (id === 'ALL') { ui.selectedCatId = null; ui.favoritesOnly = false; }
      else ui.selectedCatId = ui.selectedCatId === id ? null : id;
      render();
    };
  });

  const emptyBtn = document.getElementById('btnEmptyAction');
  if (emptyBtn) {
    emptyBtn.onclick = () => {
      if (state.perfumes.length === 0) openAddEdit('new');
      else { ui.searchQuery = ''; ui.selectedCatId = null; ui.favoritesOnly = false; ui.selectedNote = null; render(); }
    };
  }

  document.querySelectorAll('[data-toggle-fav]').forEach(btn => {
    btn.onclick = e => {
      e.stopPropagation();
      const p = state.perfumes.find(x => x.id === btn.dataset.toggleFav);
      if (p) { p.isFavorite = !p.isFavorite; saveState(); render(); }
    };
  });

  document.querySelectorAll('[data-open-perfume]').forEach(el => {
    el.onclick = () => { ui.detailPerfumeId = el.dataset.openPerfume; render(); };
  });

  // Categories
  const newCat = document.getElementById('btnNewCategory');
  if (newCat) newCat.onclick = openNewCategoryModal;

  document.querySelectorAll('[data-open-cat]').forEach(el => {
    el.onclick = () => { ui.selectedCatId = el.dataset.openCat; ui.tab = 'wardrobe'; render(); };
  });
  document.querySelectorAll('[data-del-cat]').forEach(btn => {
    btn.onclick = e => {
      e.stopPropagation();
      const cid = btn.dataset.delCat;
      state.categories = state.categories.filter(c => c.id !== cid);
      state.perfumes.forEach(p => { p.categoryIds = (p.categoryIds || []).filter(x => x !== cid); });
      saveState();
      render();
    };
  });

  // Layering Studio
  document.querySelectorAll('[data-subtab]').forEach(btn => {
    btn.onclick = () => { ui.layeringSubtab = btn.dataset.subtab; render(); };
  });
  document.querySelectorAll('[data-save-combo]').forEach(btn => {
    btn.onclick = () => {
      const [b, tp, occ] = btn.dataset.saveCombo.split('|');
      openSaveComboModal(b, tp, occ || '');
    };
  });
  document.querySelectorAll('[data-del-combo]').forEach(btn => {
    btn.onclick = () => {
      state.savedCombos = state.savedCombos.filter(c => c.id !== btn.dataset.delCombo);
      saveState();
      render();
    };
  });
  const logCustom = document.getElementById('btnLogCustomCombo');
  if (logCustom) logCustom.onclick = openCustomComboModal;

  // Pick For Me
  document.querySelectorAll('[data-pick-cat]').forEach(btn => {
    btn.onclick = () => { ui.pickCatId = btn.dataset.pickCat === 'ALL' ? null : btn.dataset.pickCat; ui.pickIndex = 0; render(); };
  });
  document.querySelectorAll('[data-pick-weather]').forEach(btn => {
    btn.onclick = () => { ui.pickWeather = btn.dataset.pickWeather; ui.pickIndex = 0; render(); };
  });
  document.querySelectorAll('[data-pick-style]').forEach(btn => {
    btn.onclick = () => { ui.pickCombo = btn.dataset.pickStyle === 'combo'; ui.pickIndex = 0; render(); };
  });
  const revealBtn = document.getElementById('btnRevealPick');
  if (revealBtn) {
    revealBtn.onclick = () => {
      if (ui.pickRevealed) ui.pickIndex++;
      else { ui.pickRevealed = true; ui.pickIndex = 0; }
      render();
    };
  }
}

function bindDetailEvents() {
  const p = state.perfumes.find(x => x.id === ui.detailPerfumeId);
  if (!p) return;

  document.getElementById('btnBackDetail').onclick = () => { ui.detailPerfumeId = null; render(); };
  document.getElementById('btnDetailFav').onclick = () => { p.isFavorite = !p.isFavorite; saveState(); render(); };
  document.getElementById('btnDetailEdit').onclick = () => openAddEdit(p.id);
  document.getElementById('btnDetailDelete').onclick = () => {
    state.perfumes = state.perfumes.filter(x => x.id !== p.id);
    ui.detailPerfumeId = null;
    saveState();
    showToast(t('Perfume removed', 'تم حذف العطر'));
    render();
  };

  document.getElementById('detailPhotoInput').onchange = e => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => { p.imageData = reader.result; saveState(); render(); };
    reader.readAsDataURL(file);
  };

  document.querySelectorAll('[data-tap-note]').forEach(btn => {
    btn.onclick = () => {
      ui.selectedNote = btn.dataset.tapNote;
      ui.detailPerfumeId = null;
      ui.tab = 'wardrobe';
      render();
    };
  });

  document.querySelectorAll('[data-open-perfume]').forEach(el => {
    el.onclick = () => { ui.detailPerfumeId = el.dataset.openPerfume; render(); };
  });

  document.querySelectorAll('[data-save-combo]').forEach(btn => {
    btn.onclick = () => {
      const [b, tp, occ] = btn.dataset.saveCombo.split('|');
      openSaveComboModal(b, tp, occ || '');
    };
  });
}

function syncDraftFromInputs() {
  const split = id => document.getElementById(id).value.split(',').map(s => s.trim()).filter(Boolean);
  draftPerfume.name = document.getElementById('inpName').value.trim();
  draftPerfume.brand = document.getElementById('inpBrand').value.trim();
  draftPerfume.concentration = document.getElementById('inpConc').value;
  draftPerfume.fragranticaUrl = document.getElementById('inpUrl').value.trim();
  draftPerfume.topNotes = split('inpTop');
  draftPerfume.heartNotes = split('inpHeart');
  draftPerfume.baseNotes = split('inpBase');
  draftPerfume.longevity = parseFloat(document.getElementById('rngLong').value);
  draftPerfume.sillage = parseFloat(document.getElementById('rngSill').value);
}

function bindAddEditEvents() {
  document.getElementById('btnCancelEdit').onclick = () => { ui.editPerfumeId = null; render(); };

  const qInput = document.getElementById('quickFillInput');
  const aiBtn = document.getElementById('btnAiAutofill');
  const scanInput = document.getElementById('inpScanBottle');

  const applySelectedMatch = (m, keepImage = true) => {
    draftPerfume = {
      ...draftPerfume,
      ...m,
      imageData: keepImage ? draftPerfume.imageData : m.imageData,
    };
    aiCandidates = [];
    showToast(t(`✨ Selected ${m.brand} — ${m.name}!`, `✨ تم اختيار ${m.brand} — ${m.name}!`));
    render();
  };

  document.querySelectorAll('[data-ai-pick]').forEach(el => {
    el.onclick = () => {
      const m = aiCandidates[Number(el.dataset.aiPick)];
      if (m) applySelectedMatch(m, true);
    };
  });

  const runAiLookup = async () => {
    const query = (document.getElementById('quickFillInput')?.value || '').trim() ||
      `${document.getElementById('inpBrand')?.value || ''} ${document.getElementById('inpName')?.value || ''}`.trim();
    if (!query) {
      showToast(t('Type a perfume name first!', 'اكتبي اسم العطر الأول!'));
      return;
    }
    if (!state.geminiApiKey) {
      openApiKeyPromptModal(() => runAiLookup());
      return;
    }
    const statusEl = document.getElementById('aiStatusText');
    const btnEl = document.getElementById('btnAiAutofill');
    if (btnEl) { btnEl.disabled = true; btnEl.textContent = '...'; }
    if (statusEl) statusEl.textContent = t('✨ Searching all matching brands & flankers...', '✨ جاري البحث في كل الشركات والإصدارات...');
    try {
      const matches = await aiSearchPerfumes(query, state.geminiApiKey, state.categories);
      if (matches.length === 1) {
        applySelectedMatch(matches[0], true);
      } else {
        aiCandidates = matches;
        render();
      }
    } catch (err) {
      if (btnEl) { btnEl.disabled = false; btnEl.textContent = '✨ AI'; }
      if (statusEl) statusEl.textContent = `⚠️ ${err.message}`;
      showToast(t('AI Auto-Fill failed: ', 'فشل جلب البيانات: ') + err.message);
    }
  };

  const runBottleScan = async (dataUrl) => {
    if (!state.geminiApiKey) {
      openApiKeyPromptModal(() => runBottleScan(dataUrl));
      return;
    }
    draftPerfume.imageData = dataUrl;
    const statusEl = document.getElementById('aiStatusText');
    if (statusEl) statusEl.textContent = t('📷 Analyzing bottle photo with AI Vision...', '📷 جاري تحليل صورة الإزازة والتعرف على البرفيوم...');
    try {
      const matches = await aiIdentifyPerfumeFromPhoto(dataUrl, state.geminiApiKey, state.categories);
      if (matches.length === 1) {
        applySelectedMatch(matches[0], true);
      } else {
        aiCandidates = matches;
        showToast(t('📷 Bottle scanned! Pick the exact match below.', '📷 تم التعرف على الإزازة! اختاري الإصدار المطابق تحت.'));
        render();
      }
    } catch (err) {
      if (statusEl) statusEl.textContent = `⚠️ ${err.message}`;
      showToast(t('Bottle scan failed: ', 'فشل التعرف على الصورة: ') + err.message);
    }
  };

  if (aiBtn) aiBtn.onclick = runAiLookup;

  const applyParsedToDraft = (parsed) => {
    syncDraftFromInputs();
    if (parsed.name) draftPerfume.name = parsed.name;
    if (parsed.brand) draftPerfume.brand = parsed.brand;
    if (parsed.concentration) draftPerfume.concentration = parsed.concentration;
    if (parsed.fragranticaUrl) draftPerfume.fragranticaUrl = parsed.fragranticaUrl;
    if (parsed.topNotes?.length) draftPerfume.topNotes = parsed.topNotes;
    if (parsed.heartNotes?.length) draftPerfume.heartNotes = parsed.heartNotes;
    if (parsed.baseNotes?.length) draftPerfume.baseNotes = parsed.baseNotes;
    if (parsed.accords?.length) draftPerfume.accords = parsed.accords;
  };

  const openSmartPasteModal = (prefillUrl = '', notice = '') => {
    const q = (document.getElementById('quickFillInput')?.value || '').trim();
    const fragSearch = prefillUrl || `https://www.fragrantica.com/search/?query=${encodeURIComponent(q || 'perfume')}`;
    openModal(`
      <div style="font-family:var(--font-display);font-size:18px;font-weight:700;margin-bottom:8px">📋 ${t('Smart Paste (Full Page or Notes)', 'لصق صفحة العطر بالكامل (مجاناً)')}</div>
      ${notice ? `<div class="spray-box" style="margin-top:0;color:var(--gold);font-weight:600">${esc(notice)}</div>` : ''}
      <p class="muted" style="margin-bottom:10px;line-height:1.45">
        ${t('Open any perfume page (Fragrantica, Parfumo, or brand site), press Ctrl+A then Ctrl+C, and paste here. Automatically extracts Name, Brand, Concentration, Pyramid Notes & Main Accords — 100% free!', 'افتحي صفحة أي عطر (فراغرانتيكا أو بارفومو أو موقع البراند)، اضغطي Ctrl+A ثم Ctrl+C واعملي Paste هنا — هيستخرج الاسم والبراند والتركيز والنوتس والأكوردز أوتوماتيك مجاناً 100%!')}
      </p>
      <a class="btn btn-outline btn-full btn-sm" href="${esc(fragSearch)}" target="_blank" rel="noopener" style="text-decoration:none;margin-bottom:10px">
        🔍 ${prefillUrl ? t('Open This Perfume Page ↗', 'افتحي صفحة العطر ده ↗') : t('Search on Fragrantica ↗', 'ابحثي على فراغرانتيكا ↗')}
      </a>
      <textarea id="smartPasteBox" rows="5" placeholder="Paste full perfume page or notes text here..."></textarea>
      <div class="row" style="margin-top:12px">
        <button class="btn btn-outline" style="flex:1" id="btnCloseModal">${t('Cancel', 'إلغاء')}</button>
        <button class="btn btn-gold" style="flex:1" id="btnApplySmartPaste">${t('Extract All Details', 'استخراج البيانات')}</button>
      </div>
    `);
    document.getElementById('btnCloseModal').onclick = closeModal;
    document.getElementById('btnApplySmartPaste').onclick = () => {
      const txt = document.getElementById('smartPasteBox').value || '';
      if (!txt.trim()) return showToast(t('Paste the page text first!', 'اعملي Paste للنص الأول!'));
      const parsed = parsePerfumeFromText(txt, { url: prefillUrl });
      applyParsedToDraft(parsed);
      closeModal();
      showToast(t('✨ Extracted perfume details & notes!', '✨ تم استخراج بيانات العطر والنوتس بنجاح!'));
      render();
    };
  };

  const importUrlBtn = document.getElementById('btnImportUrl');
  if (importUrlBtn) {
    importUrlBtn.onclick = () => {
      openModal(`
        <div style="font-family:var(--font-display);font-size:18px;font-weight:700;margin-bottom:8px">🔗 ${t('Import Perfume from URL', 'استيراد عطر من اللينك (URL)')}</div>
        <p class="muted" style="margin-bottom:10px;line-height:1.45">
          ${t('Paste a perfume link from Parfumo, a brand website, or Fragrantica. Works with zero API keys!', 'حطي لينك العطر من موقع البراند أو Parfumo أو Fragrantica وهيستخرج بياناته بدون أي API!')}
        </p>
        <div class="field">
          <label>${t('Perfume Page URL', 'لينك صفحة العطر')}</label>
          <input class="input" id="inpImportUrlBox" placeholder="https://www.parfumo.com/... or https://www.fragrantica.com/..." />
        </div>
        <div class="muted" id="urlImportStatus" style="margin-bottom:10px;font-size:11.5px"></div>
        <div class="row">
          <button class="btn btn-outline" style="flex:1" id="btnCloseModal">${t('Cancel', 'إلغاء')}</button>
          <button class="btn btn-gold" style="flex:1" id="btnRunUrlImport">${t('Fetch & Import', 'جلب البيانات')}</button>
        </div>
      `);
      document.getElementById('btnCloseModal').onclick = closeModal;
      document.getElementById('btnRunUrlImport').onclick = async () => {
        const targetUrl = (document.getElementById('inpImportUrlBox').value || '').trim();
        if (!targetUrl) return showToast(t('Paste a URL first!', 'حطي اللينك الأول!'));
        const statusEl = document.getElementById('urlImportStatus');
        const btn = document.getElementById('btnRunUrlImport');
        btn.disabled = true;
        statusEl.textContent = t('Fetching page...', 'جاري قراءة الصفحة...');
        try {
          const res = await fetch(`/api/import-url?url=${encodeURIComponent(targetUrl)}`);
          const data = await res.json();
          if (data.blocked) {
            // Still parse brand/name from URL path!
            const urlHint = parsePerfumeFromText('', { url: targetUrl });
            applyParsedToDraft(urlHint);
            openSmartPasteModal(
              targetUrl,
              t('This site blocks automatic server fetching (Cloudflare). We already filled the URL/Name — open it below, press Ctrl+A then Ctrl+C, and paste here!', 'الموقع ده عليه حماية ضد السحب التلقائي (Cloudflare). ملينا الاسم واللينك — افتحيه تحت، اضغطي Ctrl+A ثم Ctrl+C واعملي Paste هنا!')
            );
            return;
          }
          const parsed = parsePerfumeFromText(data.text || '', {
            title: data.title,
            description: data.description,
            url: data.finalUrl || targetUrl,
          });
          applyParsedToDraft(parsed);
          closeModal();
          showToast(t('✨ Imported perfume from URL!', '✨ تم استيراد بيانات العطر من اللينك!'));
          render();
        } catch (err) {
          btn.disabled = false;
          statusEl.textContent = `⚠️ ${err.message}`;
        }
      };
    };
  }

  const smartPasteBtn = document.getElementById('btnSmartPaste');
  if (smartPasteBtn) {
    smartPasteBtn.onclick = () => openSmartPasteModal();
  }

  if (scanInput) {
    scanInput.onchange = e => {
      const file = e.target.files?.[0];
      if (!file) return;
      const reader = new FileReader();
      reader.onload = () => runBottleScan(reader.result);
      reader.readAsDataURL(file);
    };
  }

  if (qInput) {
    qInput.oninput = e => {
      const q = e.target.value.trim().toLowerCase();
      const box = document.getElementById('quickFillResults');
      if (!q) { box.innerHTML = ''; return; }
      const matches = QUICK_FILL_CATALOG.filter(p =>
        p.name.toLowerCase().includes(q) || p.brand.toLowerCase().includes(q)
      ).slice(0, 5);
      box.innerHTML = matches.map((m, i) => `
        <div class="quick-match-item" data-qf-idx="${i}">
          <div>
            <div style="font-weight:700;font-size:13px">${esc(m.name)}</div>
            <div class="muted">${esc(m.brand)} • ${esc(m.concentration)}</div>
          </div>
          <span style="color:var(--gold);font-weight:800">⚡</span>
        </div>
      `).join('');
      box.querySelectorAll('[data-qf-idx]').forEach(el => {
        el.onclick = () => {
          const m = matches[Number(el.dataset.qfIdx)];
          draftPerfume = {
            ...draftPerfume,
            name: m.name,
            brand: m.brand,
            concentration: m.concentration,
            topNotes: [...m.topNotes],
            heartNotes: [...m.heartNotes],
            baseNotes: [...m.baseNotes],
            accords: JSON.parse(JSON.stringify(m.accords)),
            seasons: { ...m.seasons },
            dayScore: m.dayScore,
            nightScore: m.nightScore,
            longevity: m.longevity,
            sillage: m.sillage,
            categoryIds: [...m.categoryIds],
            fragranticaUrl: m.fragranticaUrl,
          };
          showToast(t('Prefilled Fragrantica notes & accords!', 'تمت تعبئة النوتس والأكوردز بنجاح!'));
          render();
        };
      });
    };
  }

  document.getElementById('inpPhoto').onchange = e => {
    const file = e.target.files?.[0];
    if (!file) return;
    syncDraftFromInputs();
    const reader = new FileReader();
    reader.onload = () => { draftPerfume.imageData = reader.result; render(); };
    reader.readAsDataURL(file);
  };

  const remPhoto = document.getElementById('btnRemoveDraftPhoto');
  if (remPhoto) remPhoto.onclick = () => { syncDraftFromInputs(); draftPerfume.imageData = null; render(); };

  document.querySelectorAll('[data-draft-cat]').forEach(btn => {
    btn.onclick = () => {
      syncDraftFromInputs();
      const cid = btn.dataset.draftCat;
      if (draftPerfume.categoryIds.includes(cid)) {
        draftPerfume.categoryIds = draftPerfume.categoryIds.filter(x => x !== cid);
      } else {
        draftPerfume.categoryIds.push(cid);
      }
      render();
    };
  });

  document.querySelectorAll('[data-del-accord]').forEach(btn => {
    btn.onclick = () => {
      syncDraftFromInputs();
      draftPerfume.accords.splice(Number(btn.dataset.delAccord), 1);
      render();
    };
  });

  document.getElementById('btnAddAccord').onclick = () => {
    syncDraftFromInputs();
    const name = document.getElementById('selNewAccord').value;
    if (!draftPerfume.accords.some(a => a.name.toLowerCase() === name.toLowerCase())) {
      draftPerfume.accords.push({ name, intensity: 0.78 });
    }
    render();
  };

  document.getElementById('rngLong').oninput = e => {
    document.getElementById('lblLong').textContent = parseFloat(e.target.value).toFixed(1);
  };
  document.getElementById('rngSill').oninput = e => {
    document.getElementById('lblSill').textContent = parseFloat(e.target.value).toFixed(1);
  };

  const doSave = () => {
    syncDraftFromInputs();
    if (!draftPerfume.name || !draftPerfume.brand) {
      showToast(t('Please enter perfume name & brand', 'من فضلك اكتبي اسم العطر والبراند'));
      return;
    }
    if (ui.editPerfumeId === 'new') {
      state.perfumes.unshift(draftPerfume);
      showToast(t('Perfume added to your wardrobe!', 'تمت إضافة العطر لخزانتك!'));
    } else {
      const idx = state.perfumes.findIndex(x => x.id === draftPerfume.id);
      if (idx !== -1) state.perfumes[idx] = draftPerfume;
      showToast(t('Perfume updated!', 'تم تحديث بيانات العطر!'));
    }
    saveState();
    ui.editPerfumeId = null;
    render();
  };

  document.getElementById('btnSavePerfumeTop').onclick = doSave;
  document.getElementById('btnSavePerfumeBottom').onclick = doSave;
}

render();
