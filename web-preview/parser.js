// Sillage Offline Smart Parser (Full-Page Copy/Paste + URL Metadata Parser)
// Works 100% locally with ZERO API calls!

const NOTE_TO_ACCORD_HINTS = [
  { keywords: ['vanilla', 'tonka', 'coumarin'], accord: 'Vanilla' },
  { keywords: ['amber', 'amberwood', 'ambergris', 'benzoin', 'labdanum'], accord: 'Amber' },
  { keywords: ['oud', 'agarwood'], accord: 'Oud' },
  { keywords: ['rose', 'damask', 'turkish rose', 'bulgarian rose'], accord: 'Rose' },
  { keywords: ['jasmine', 'tuberose', 'orange blossom', 'neroli', 'gardenia', 'ylang'], accord: 'White Floral' },
  { keywords: ['peony', 'iris', 'violet', 'orchid', 'magnolia', 'freesia', 'lily'], accord: 'Floral' },
  { keywords: ['bergamot', 'lemon', 'mandarin', 'orange', 'grapefruit', 'lime', 'yuzu', 'citron'], accord: 'Citrus' },
  { keywords: ['sandalwood', 'cedar', 'vetiver', 'cashmeran', 'birch', 'oak', 'pine', 'wood'], accord: 'Woody' },
  { keywords: ['musk', 'white musk', 'ambrette'], accord: 'Musk' },
  { keywords: ['praline', 'caramel', 'sugar', 'honey', 'chocolate', 'cacao', 'marshmallow', 'dates'], accord: 'Sweet' },
  { keywords: ['cinnamon', 'cardamom', 'nutmeg', 'clove', 'saffron', 'ginger'], accord: 'Warm Spicy' },
  { keywords: ['pink pepper', 'black pepper', 'pepper', 'coriander', 'juniper'], accord: 'Fresh Spicy' },
  { keywords: ['lavender', 'sage', 'rosemary', 'mint', 'basil', 'thyme'], accord: 'Aromatic' },
  { keywords: ['pear', 'peach', 'cherry', 'litchi', 'lychee', 'apple', 'pineapple', 'plum', 'berry', 'currant', 'quince', 'fig', 'mango', 'coconut'], accord: 'Fruity' },
  { keywords: ['sea salt', 'marine', 'water', 'aquatic', 'algae', 'ozonic'], accord: 'Aquatic' },
  { keywords: ['coffee', 'espresso'], accord: 'Coffee' },
  { keywords: ['patchouli', 'oakmoss', 'moss'], accord: 'Patchouli' },
  { keywords: ['leather', 'suede'], accord: 'Leather' },
  { keywords: ['incense', 'smoke', 'tobacco', 'myrrh'], accord: 'Smoky' },
  { keywords: ['almond', 'pistachio', 'hazelnut'], accord: 'Almond' },
  { keywords: ['cognac', 'rum', 'whiskey', 'liqueur', 'boozy'], accord: 'Boozy' },
];

function _cleanNoteList(str) {
  return (str || '')
    .replace(/\band\b/gi, ',')
    .split(/[,;•|/\n]+/)
    .map(s => s.replace(/^(is|are|:|-|\*)\s*/i, '').replace(/\.$/, '').trim())
    .filter(s => s.length >= 2 && s.length <= 42 && !/^(notes?|perfume|fragrance|read more|vote|votes)$/i.test(s));
}

function _uniqueStrings(list) {
  const seen = new Set();
  const out = [];
  for (const item of list) {
    const k = item.toLowerCase();
    if (!seen.has(k)) {
      seen.add(k);
      out.push(item);
    }
  }
  return out;
}

function parsePerfumeFromText(rawText, meta = {}) {
  const text = (rawText || '').replace(/\r/g, '');
  const title = (meta.title || '').trim();
  const desc = (meta.description || '').trim();
  const combined = `${title}\n${desc}\n${text}`;

  let name = '';
  let brand = '';
  let concentration = 'EDP';

  // 1. Detect Concentration
  if (/\bextrait de parfum\b/i.test(combined)) concentration = 'Extrait de Parfum';
  else if (/\belixir\b/i.test(combined)) concentration = 'Elixir';
  else if (/\beau de toilette\b|\bEDT\b/.test(combined)) concentration = 'EDT';
  else if (/\beau de cologne\b|\bcologne\b/i.test(combined)) concentration = 'Cologne';
  else if (/\bbody mist\b|\bhair mist\b/i.test(combined)) concentration = 'Body Mist';
  else if (/\bparfum\b/i.test(combined) && !/\beau de parfum\b/i.test(combined)) concentration = 'Parfum';
  else concentration = 'EDP';

  // 2. Detect Name & Brand from Fragrantica/Parfumo title or first lines
  // Pattern: "La Vie Est Belle Vanille Nude Lancôme for women" or "Baccarat Rouge 540 by Maison Francis Kurkdjian"
  const titleSource = title || text.split('\n').map(l => l.trim()).find(l => l.length > 3 && l.length < 110) || '';
  const byMatch = titleSource.match(/^(.+?)\s+by\s+([^|\-–—]+)/i);
  const fragranticaSent = combined.match(/^([A-Z0-9][^.\n]{2,65}?)\s+by\s+([A-Z][^.\n]{1,45}?)\s+is\s+a\b/m);

  if (fragranticaSent) {
    name = fragranticaSent[1].trim();
    brand = fragranticaSent[2].trim();
  } else if (byMatch) {
    name = byMatch[1].trim();
    brand = byMatch[2].replace(/\s+for\s+(women|men|women and men).*/i, '').trim();
  } else if (titleSource) {
    const cleanTitle = titleSource
      .replace(/\s*[-|–—]\s*(Fragrantica|Parfumo|Sephora|Ulta).*$/i, '')
      .replace(/\s+for\s+(women|men|women and men).*$/i, '')
      .trim();
    const dashParts = cleanTitle.split(/\s*[-–—|]\s*/);
    if (dashParts.length >= 2) {
      brand = dashParts[0].trim();
      name = dashParts[1].trim();
    } else {
      name = cleanTitle;
    }
  }

  // Also parse brand/name from URL path if provided (e.g. /perfume/Lancome/La-Vie-Est-Belle-1234.html)
  if (meta.url) {
    const fragUrlMatch = meta.url.match(/fragrantica\.com\/perfume\/([^/]+)\/([^/?#]+?)(?:-\d+)?\.html/i);
    const parfumoUrlMatch = meta.url.match(/parfumo\.com\/Perfumes\/([^/]+)\/([^/?#]+)/i);
    if (fragUrlMatch) {
      if (!brand) brand = decodeURIComponent(fragUrlMatch[1]).replace(/-/g, ' ');
      if (!name) name = decodeURIComponent(fragUrlMatch[2]).replace(/-/g, ' ');
    } else if (parfumoUrlMatch) {
      if (!brand) brand = decodeURIComponent(parfumoUrlMatch[1]).replace(/[-_]/g, ' ');
      if (!name) name = decodeURIComponent(parfumoUrlMatch[2]).replace(/[-_]/g, ' ');
    }
  }

  // 3. Parse Top / Heart / Base Notes
  let topNotes = [];
  let heartNotes = [];
  let baseNotes = [];

  // Pattern A: Fragrantica prose ("Top notes are ...; middle notes are ...; base notes are ...")
  const topProse = combined.match(/top notes?\s*(?:are|is|:)\s*([^;.\n]+)/i);
  const midProse = combined.match(/(?:middle|heart) notes?\s*(?:are|is|:)\s*([^;.\n]+)/i);
  const baseProse = combined.match(/base notes?\s*(?:are|is|:)\s*([^;.\n]+)/i);

  if (topProse) topNotes = _cleanNoteList(topProse[1]);
  if (midProse) heartNotes = _cleanNoteList(midProse[1]);
  if (baseProse) baseNotes = _cleanNoteList(baseProse[1]);

  // Pattern B: Vertical pyramid headings copied from Fragrantica / Parfumo
  if (!topNotes.length && !heartNotes.length && !baseNotes.length) {
    const lines = text.split('\n').map(l => l.trim()).filter(Boolean);
    let mode = null;
    for (const line of lines) {
      if (/^top notes?$/i.test(line)) { mode = 'top'; continue; }
      if (/^(middle|heart) notes?$/i.test(line)) { mode = 'heart'; continue; }
      if (/^base notes?$/i.test(line)) { mode = 'base'; continue; }
      if (/^(main accords|perfume pyramid|longevity|sillage|pros|cons|reviews?|similar|reminds me)/i.test(line)) {
        mode = null;
        continue;
      }
      if (mode && line.length >= 2 && line.length <= 36 && !/^\d+$/.test(line)) {
        if (mode === 'top' && topNotes.length < 8) topNotes.push(line);
        else if (mode === 'heart' && heartNotes.length < 8) heartNotes.push(line);
        else if (mode === 'base' && baseNotes.length < 8) baseNotes.push(line);
      }
    }
  }

  topNotes = _uniqueStrings(topNotes);
  heartNotes = _uniqueStrings(heartNotes);
  baseNotes = _uniqueStrings(baseNotes);

  // 4. Detect Main Accords (from copied "main accords" section OR inferred from notes)
  const accords = [];
  const accordsBlock = text.match(/main accords\s*\n([\s\S]{5,350})/i);
  if (accordsBlock) {
    const lines = accordsBlock[1].split('\n').map(l => l.trim()).filter(Boolean);
    for (const line of lines) {
      if (/^(perfume|fragrance|top notes|vote|search|by )/i.test(line)) break;
      const matched = COMMON_ACCORDS.find(a => a.toLowerCase() === line.toLowerCase());
      if (matched && !accords.some(x => x.name === matched)) {
        const intensity = Math.max(0.45, 1.0 - accords.length * 0.11);
        accords.push({ name: matched, intensity: Number(intensity.toFixed(2)) });
      }
      if (accords.length >= 6) break;
    }
  }

  // Fallback: infer Main Accords from parsed notes
  if (accords.length === 0) {
    const allNotesLower = [...topNotes, ...heartNotes, ...baseNotes].join(' ').toLowerCase();
    const counts = {};
    for (const rule of NOTE_TO_ACCORD_HINTS) {
      for (const kw of rule.keywords) {
        if (allNotesLower.includes(kw)) {
          counts[rule.accord] = (counts[rule.accord] || 0) + 1;
        }
      }
    }
    const sorted = Object.entries(counts).sort((a, b) => b[1] - a[1]).slice(0, 5);
    sorted.forEach(([accName], idx) => {
      accords.push({
        name: accName,
        intensity: Number(Math.max(0.48, 1.0 - idx * 0.12).toFixed(2)),
      });
    });
  }

  return {
    name,
    brand,
    concentration,
    topNotes,
    heartNotes,
    baseNotes,
    accords,
    fragranticaUrl: meta.url || '',
  };
}
