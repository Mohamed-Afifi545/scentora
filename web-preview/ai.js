// Sillage AI Service (Gemini 3.5 Flash Lite) — Multi-Match Text Search + Bottle Photo Vision

const GEMINI_MODEL = 'gemini-3.5-flash-lite';

function _normalizeAiPerfume(parsed, fallbackQuery, categories) {
  const validCatIds = new Set((categories || []).map(c => c.id));
  const filteredCats = Array.isArray(parsed.categoryIds)
    ? parsed.categoryIds.filter(id => validCatIds.has(id))
    : [];

  return {
    name: parsed.name || fallbackQuery || 'Unknown Perfume',
    brand: parsed.brand || '',
    concentration: CONCENTRATIONS.includes(parsed.concentration) ? parsed.concentration : 'EDP',
    topNotes: Array.isArray(parsed.topNotes) ? parsed.topNotes : [],
    heartNotes: Array.isArray(parsed.heartNotes) ? parsed.heartNotes : [],
    baseNotes: Array.isArray(parsed.baseNotes) ? parsed.baseNotes : [],
    accords: Array.isArray(parsed.accords) && parsed.accords.length
      ? parsed.accords.map(a => ({
          name: String(a.name || 'Woody'),
          intensity: Math.max(0.2, Math.min(1.0, Number(a.intensity) || 0.7)),
        }))
      : [{ name: 'Amber', intensity: 0.9 }],
    seasons: {
      spring: Number(parsed.seasons?.spring ?? 0.6),
      summer: Number(parsed.seasons?.summer ?? 0.5),
      fall: Number(parsed.seasons?.fall ?? 0.7),
      winter: Number(parsed.seasons?.winter ?? 0.6),
    },
    dayScore: Number(parsed.dayScore ?? 0.6),
    nightScore: Number(parsed.nightScore ?? 0.6),
    longevity: Math.max(1, Math.min(5, Number(parsed.longevity ?? 3.8))),
    sillage: Math.max(1, Math.min(5, Number(parsed.sillage ?? 3.5))),
    categoryIds: filteredCats,
    fragranticaUrl: parsed.fragranticaUrl ||
      `https://www.fragrantica.com/search/?query=${encodeURIComponent((parsed.brand || '') + ' ' + (parsed.name || fallbackQuery || ''))}`,
  };
}

function _buildSchemaInstruction(categories) {
  const catList = (categories || []).map(c => `${c.id} (${c.nameEn})`).join(', ');
  return `Return a JSON object with a "matches" array containing ALL distinct matching perfumes across DIFFERENT brands/houses (up to 12 matches).
Format:
{
  "matches": [
    {
      "name": "Exact Perfume Name (include flanker if any)",
      "brand": "Perfume House / Brand",
      "concentration": "EDP | EDT | Parfum | Extrait de Parfum | Elixir | Cologne | Body Mist",
      "topNotes": ["Note 1", "Note 2"],
      "heartNotes": ["Note 1", "Note 2"],
      "baseNotes": ["Note 1", "Note 2"],
      "accords": [
        {"name": "Primary Accord", "intensity": 1.0},
        {"name": "Second Accord", "intensity": 0.85},
        {"name": "Third Accord", "intensity": 0.72},
        {"name": "Fourth Accord", "intensity": 0.60},
        {"name": "Fifth Accord", "intensity": 0.48}
      ],
      "seasons": {"spring": 0.0-1.0, "summer": 0.0-1.0, "fall": 0.0-1.0, "winter": 0.0-1.0},
      "dayScore": 0.0-1.0,
      "nightScore": 0.0-1.0,
      "longevity": 1.0-5.0,
      "sillage": 1.0-5.0,
      "categoryIds": ["pick 1 to 3 matching IDs from: ${catList}"],
      "fragranticaUrl": "https://www.fragrantica.com/search/?query=Brand+Name"
    }
  ]
}
Use standard Fragrantica accord names (Amber, Vanilla, Woody, White Floral, Rose, Floral, Citrus, Sweet, Warm Spicy, Fresh Spicy, Oud, Musk, Powdery, Fruity, Aromatic, Fresh, Aquatic, Leather, Smoky, Coffee, Patchouli, Green, Balsamic, Gourmand, Boozy, Almond, Tobacco).`;
}

function _extractJson(rawText) {
  const cleaned = rawText
    .replace(/```json\s*/gi, '')
    .replace(/```/g, '')
    .trim();
  try {
    return JSON.parse(cleaned);
  } catch (_) {
    const firstBrace = cleaned.indexOf('{');
    const lastBrace = cleaned.lastIndexOf('}');
    if (firstBrace !== -1 && lastBrace > firstBrace) {
      return JSON.parse(cleaned.slice(firstBrace, lastBrace + 1));
    }
    throw new Error('Could not parse AI JSON response');
  }
}

async function _callGemini(apiKey, parts, fallbackQuery, categories, useSearchGrounding = false) {
  if (!apiKey || !apiKey.trim()) {
    throw new Error('NO_API_KEY');
  }

  const url = `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${encodeURIComponent(apiKey.trim())}`;

  const payload = {
    contents: [{ parts }],
    generationConfig: {
      temperature: 0.2,
    },
  };

  if (useSearchGrounding) {
    payload.tools = [{ google_search: {} }];
  } else {
    payload.generationConfig.responseMimeType = 'application/json';
  }

  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  });

  if (!res.ok) {
    // If search grounding hits quota/permission limits (400/403/429), gracefully fall back
    if (useSearchGrounding && (res.status === 400 || res.status === 403 || res.status === 429)) {
      return _callGemini(apiKey, parts, fallbackQuery, categories, false);
    }
    let errMsg = `HTTP ${res.status}`;
    try {
      const errJson = await res.json();
      errMsg = errJson?.error?.message || errMsg;
    } catch (_) {}
    throw new Error(errMsg);
  }

  const data = await res.json();
  const textParts = (data?.candidates?.[0]?.content?.parts || [])
    .map(p => p.text)
    .filter(Boolean);
  const rawText = textParts.join('\n').trim();
  if (!rawText) throw new Error('Empty AI response');

  const parsed = _extractJson(rawText);
  const rawList = Array.isArray(parsed.matches)
    ? parsed.matches
    : (Array.isArray(parsed) ? parsed : [parsed]);

  return rawList.map(item => _normalizeAiPerfume(item, fallbackQuery, categories));
}

/**
 * Searches by perfume name or flanker phrase using LIVE Google Search grounding
 * so brand-new 2025/2026 releases and cross-brand flankers are always found!
 */
async function aiSearchPerfumes(query, apiKey, categories) {
  const prompt = `You are a master perfumer and Fragrantica research expert.
Find ALL real perfumes (including recent 2024–2026 designer, niche, indie, and Arabian releases) matching or containing the name/flanker: "${query}".

CRITICAL RULES:
1. DO NOT restrict results to a single brand or maison! Include standalone perfumes AND flankers of larger lines across ALL different perfume houses worldwide (e.g. if the user types "Vanille Nude", include "La Vie Est Belle Vanille Nude" by Lancôme alongside other houses).
2. Maximize BRAND DIVERSITY: return up to 12 distinct real perfumes prioritizing exact name/flanker matches and different houses. Never invent fake perfumes.
3. Output ONLY raw valid JSON (no markdown, no explanation outside JSON).
${_buildSchemaInstruction(categories)}`;

  return _callGemini(apiKey, [{ text: prompt }], query, categories, false);
}

/**
 * Identifies a perfume from a bottle photo (data URL) using Gemini Vision
 * and returns the best match(es) with full Fragrantica-style notes & accords.
 */
async function aiIdentifyPerfumeFromPhoto(dataUrl, apiKey, categories) {
  const match = /^data:([^;]+);base64,(.+)$/.exec(dataUrl || '');
  if (!match) throw new Error('Invalid image format');
  const mimeType = match[1];
  const base64Data = match[2];

  const prompt = `You are a master perfumer and Fragrantica expert with sharp visual recognition.
Carefully inspect this perfume bottle photo (label text, logo, bottle shape, cap, color, concentration).
Identify the exact perfume. If the bottle could be one of 2-3 close flankers (e.g. EDP vs Parfum vs Intense), return them ranked from most likely to least likely (up to 4 matches).
Output ONLY raw valid JSON (no markdown, no explanation outside JSON).
${_buildSchemaInstruction(categories)}`;

  return _callGemini(
    apiKey,
    [
      { text: prompt },
      { inlineData: { mimeType, data: base64Data } },
    ],
    '',
    categories,
    false
  );
}
