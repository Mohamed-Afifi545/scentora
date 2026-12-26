import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/perfume.dart';
import '../services/perfume_parser.dart';
import '../state/app_state.dart';
import '../widgets/platform_image_stub.dart'
    if (dart.library.io) '../widgets/platform_image_io.dart' as platform_img;

class FragranticaBrowserScreen extends StatefulWidget {
  final String initialQuery;

  const FragranticaBrowserScreen({super.key, this.initialQuery = ''});

  @override
  State<FragranticaBrowserScreen> createState() =>
      _FragranticaBrowserScreenState();
}

class _FragranticaBrowserScreenState extends State<FragranticaBrowserScreen> {
  late final WebViewController? _controller;
  int _progress = 0;
  String _currentUrl = '';
  bool _isExtracting = false;

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuery.trim();
    final startUrl = q.isNotEmpty
        ? 'https://www.fragrantica.com/search/?query=${Uri.encodeComponent(q)}'
        : 'https://www.fragrantica.com/';
    _currentUrl = startUrl;

    if (kIsWeb) {
      _controller = null;
      return;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageStarted: (url) {
            if (mounted) setState(() => _currentUrl = url);
          },
          onPageFinished: (url) {
            if (mounted) setState(() => _currentUrl = url);
          },
        ),
      )
      ..loadRequest(Uri.parse(startUrl));
  }

  bool get _isOnPerfumePage =>
      _currentUrl.toLowerCase().contains('/perfume/') &&
      _currentUrl.toLowerCase().contains('.html');

  /// Comprehensive Fragrantica DOM extractor:
  /// Extracts Name, Brand, Concentration, Bottle Image URL, Main Accords (+widths),
  /// Full Pyramid (Top / Middle / Base), Real Seasons & Day/Night votes,
  /// and Real Longevity & Sillage community votes!
  static const String _domExtractorJs = r'''
(() => {
  try {
    const clean = (s) => (s || '').replace(/\s+/g, ' ').trim();
    const url = window.location.href;

    // 1. Name & Brand from structured DOM
    let brand = '';
    const brandEl =
      document.querySelector('p[itemprop="brand"] span[itemprop="name"]') ||
      document.querySelector('[itemprop="brand"] [itemprop="name"]') ||
      document.querySelector('a[href*="/designers/"] span') ||
      document.querySelector('a[href*="/designers/"]');
    if (brandEl) brand = clean(brandEl.textContent);

    let name = '';
    const h1 = document.querySelector('h1[itemprop="name"]') || document.querySelector('h1');
    if (h1) {
      const clone = h1.cloneNode(true);
      clone.querySelectorAll('small').forEach(el => el.remove());
      clone.querySelectorAll('span').forEach(el => {
        const st = clean(el.textContent).toLowerCase();
        if (/^for\s+(women and men|women|men)$/.test(st) || /^(للجنسين|للنساء|للرجال)$/.test(st)) {
          el.remove();
        }
      });
      name = clean(clone.textContent);
    }
    name = name.replace(/\s+for\s+(women and men|women|men)$/i, '').trim();
    name = name.replace(/\s+(للجنسين|للنساء|للرجال)$/i, '').trim();
    if (brand && name.toLowerCase().endsWith(brand.toLowerCase())) {
      name = clean(name.slice(0, name.length - brand.length));
    }

    const slugM = url.match(/\/perfume\/([^/]+)\/([^/?#]+?)(?:-\d+)?\.html/i);
    if (slugM) {
      if (!brand) brand = decodeURIComponent(slugM[1]).replace(/-/g, ' ');
      if (!name) name = decodeURIComponent(slugM[2]).replace(/-/g, ' ');
    }

    // 2. Official Bottle Image URL
    let imageUrl = '';
    const imgEl =
      document.querySelector('img[itemprop="image"]') ||
      document.querySelector('picture img[src*="fimgs.net/mdimg/perfume"]') ||
      document.querySelector('img[src*="fimgs.net/mdimg/perfume"]');
    if (imgEl) {
      imageUrl = imgEl.getAttribute('src') || imgEl.getAttribute('data-src') || '';
    }
    if (!imageUrl) {
      const ogImg = document.querySelector('meta[property="og:image"]');
      if (ogImg) imageUrl = ogImg.getAttribute('content') || '';
    }

    // 3. Concentration
    const descEl = document.querySelector('[itemprop="description"]');
    const descText = clean(descEl ? descEl.textContent : '');
    let concentration = 'EDP';
    const checkStr = (name + ' ' + (document.title || '') + ' ' + descText.slice(0, 200)).toLowerCase();
    if (checkStr.includes('extrait')) concentration = 'Extrait de Parfum';
    else if (checkStr.includes('elixir')) concentration = 'Elixir';
    else if (checkStr.includes('eau de toilette') || /\bedt\b/.test(checkStr)) concentration = 'EDT';
    else if (checkStr.includes('cologne')) concentration = 'Cologne';
    else if (checkStr.includes('body mist') || checkStr.includes('hair mist')) concentration = 'Body Mist';
    else if (checkStr.includes('parfum') && !checkStr.includes('eau de parfum')) concentration = 'Parfum';

    // 4. Main Accords (classic .accord-bar + Tailwind mobile heading container + styled chips)
    const accords = [];
    const pushAccord = (rawLabel, rawWidth, idx) => {
      const label = clean(rawLabel);
      if (!label || label.length > 28) return;
      const pct = rawWidth
        ? Math.max(0.35, Math.min(1.0, rawWidth / 100.0))
        : Math.max(0.45, 1.0 - idx * 0.11);
      const titleLabel = label.replace(/\b\w/g, c => c.toUpperCase());
      if (!accords.some(a => a.name.toLowerCase() === titleLabel.toLowerCase())) {
        accords.push({ name: titleLabel, intensity: Number(pct.toFixed(2)) });
      }
    };

    const parseWidth = (el) => {
      const styleStr = el.getAttribute('style') || '';
      const m = styleStr.match(/width:\s*([\d.]+)%/i);
      if (m) return parseFloat(m[1]);
      if (el.parentElement) {
        const pRect = el.parentElement.getBoundingClientRect();
        const rect = el.getBoundingClientRect();
        if (pRect.width > 40 && rect.width > 10) {
          return (rect.width / pRect.width) * 100.0;
        }
      }
      return null;
    };

    // A) Fragrantica 2026 direct "main accords" heading -> sibling bar stack
    const allHeadingEls = Array.from(document.querySelectorAll('h1,h2,h3,h4,h5,h6,div,span,p'));
    const accordHeading = allHeadingEls.find(el => {
      if (el.children.length > 1) return false;
      const t = clean(el.textContent).toLowerCase();
      return t === 'main accords' || t === 'الأكوردات الرئيسية';
    });
    if (accordHeading && accordHeading.nextElementSibling) {
      const siblingBars = Array.from(accordHeading.nextElementSibling.querySelectorAll('div[style*="width"], div[style*="background"]')).filter(el => {
        if (el.children.length > 1) return false;
        const txt = clean(el.textContent);
        return txt.length >= 2 && txt.length <= 28 && !/\d/.test(txt);
      });
      siblingBars.forEach((bar, idx) => pushAccord(bar.textContent, parseWidth(bar), idx));
    }

    // B) Classic Fragrantica .accord-bar
    if (!accords.length) {
      document.querySelectorAll('.accord-bar, .accord-box > div').forEach((bar, idx) => {
        pushAccord(bar.textContent, parseWidth(bar), idx);
      });
    }

    // C) Broader container around "main accords" heading
    if (!accords.length && accordHeading) {
      const container = accordHeading.closest('section, .cell, div.grid-x, div') || accordHeading.parentElement;
      const searchRoot = container && container.parentElement ? container.parentElement : container;
      if (searchRoot) {
        const bars = Array.from(searchRoot.querySelectorAll('div, span')).filter(el => {
          if (el === accordHeading || el.children.length > 1) return false;
          const st = (el.getAttribute('style') || '').toLowerCase();
          const txt = clean(el.textContent);
          return (st.includes('background') || st.includes('width:')) &&
            txt.length >= 3 && txt.length <= 24 && !/\d/.test(txt) &&
            txt.toLowerCase() !== 'main accords';
        });
        bars.forEach((bar, idx) => pushAccord(bar.textContent, parseWidth(bar), idx));
      }
    }

    // D) Last-resort known accord vocabulary scan
    if (!accords.length) {
      const knownAccordWords = new Set([
        'sweet','fruity','vanilla','citrus','floral','white floral','yellow floral','rose',
        'woody','amber','musky','musk','powdery','oud','warm spicy','fresh spicy','soft spicy',
        'aromatic','fresh','aquatic','marine','ozonic','green','earthy','patchouli','leather',
        'smoky','tobacco','balsamic','gourmand','caramel','lactonic','almond','nutty','coffee',
        'cacao','honey','tropical','cherry','coconut','boozy','rum','iris','violet','lavender',
        'herbal','mossy','animalic','metallic','mineral','soapy','aldehydic','sour','salty'
      ]);
      Array.from(document.querySelectorAll('div, span')).forEach((el, idx) => {
        if (el.children.length > 1) return;
        const txt = clean(el.textContent).toLowerCase();
        if (knownAccordWords.has(txt)) {
          const st = (el.getAttribute('style') || '').toLowerCase();
          if (st.includes('background') || st.includes('width')) {
            pushAccord(txt, parseWidth(el), idx);
          }
        }
      });
    }

    // 5. Pyramid Notes strictly from #pyramid (Fragrantica 2026 + classic) + prose merge for ANY missing tier
    const topNotes = [];
    const heartNotes = [];
    const baseNotes = [];

    const readNoteText = (a) => {
      // Fragrantica 2026: <a class="pyramid-note-link">...<span class="pyramid-note-label">Saffron</span></a>
      const lbl = a.querySelector('.pyramid-note-label');
      if (lbl && clean(lbl.textContent)) return clean(lbl.textContent);
      const selfTxt = clean(a.textContent);
      if (selfTxt && selfTxt.length >= 2 && selfTxt.length <= 40) return selfTxt;
      const img = a.querySelector('img');
      if (img && clean(img.getAttribute('alt'))) return clean(img.getAttribute('alt'));
      // Classic Fragrantica: empty overlay <a> inside single-note wrapper <div>
      const parent = a.parentElement;
      if (parent && parent.querySelectorAll('a[href*="/notes/"]').length === 1) {
        return clean(parent.textContent);
      }
      return '';
    };

    const pyramid = document.querySelector('#pyramid') || document.querySelector('[class*="pyramid"]');
    if (pyramid) {
      const extractLinks = (container) => {
        const out = [];
        if (!container) return out;
        container.querySelectorAll('a[href*="/notes/"]').forEach(a => {
          const txt = readNoteText(a);
          if (txt && txt.length >= 2 && txt.length <= 40 && !out.includes(txt)) {
            out.push(txt);
          }
        });
        return out;
      };

      const findNotesContainerAfter = (headingEl) => {
        // Check siblings of headingEl first, then siblings of headingEl.parentElement
        // (Fragrantica 2026 wraps <h4><span>Top Notes</span></h4> inside <div class="relative">)
        const anchors = [headingEl, headingEl.parentElement].filter(el => el && el !== pyramid);
        for (const anchor of anchors) {
          let sib = anchor.nextElementSibling;
          let hops = 0;
          while (sib && hops < 4) {
            if (sib.querySelector && (sib.querySelector('.pyramid-level-container') || sib.querySelector('a[href*="/notes/"]'))) {
              return sib;
            }
            sib = sib.nextElementSibling;
            hops++;
          }
        }
        return null;
      };

      const headings = Array.from(pyramid.querySelectorAll('h4, h3, h5, b, strong'));
      headings.forEach(h => {
        if (h.children.length > 2) return;
        const t = clean(h.textContent).toLowerCase();
        if (t.length > 28) return;
        const isTop = t === 'top notes' || t === 'top note' || t.includes('إفتتاحية') || t.includes('مقدمة');
        const isMid = t === 'middle notes' || t === 'middle note' || t === 'heart notes' || t === 'heart note' || t.includes('قلب العطر');
        const isBase = t === 'base notes' || t === 'base note' || t.includes('قاعدة العطر');
        if (!isTop && !isMid && !isBase) return;
        const section = findNotesContainerAfter(h);
        if (!section) return;
        if (isTop) topNotes.push(...extractLinks(section));
        else if (isMid) heartNotes.push(...extractLinks(section));
        else if (isBase) baseNotes.push(...extractLinks(section));
      });
    }

    const proseSource = descText || (document.body ? document.body.innerText.slice(0, 6000) : '');
    const splitNotes = (s) => (s || '')
      .replace(/\band\b/gi, ',')
      .replace(/ و /g, ',')
      .replace(/،/g, ',')
      .split(/[,;]+/)
      .map(x => clean(x).replace(/\.$/, ''))
      .filter(x => x.length >= 2 && x.length <= 42);
    const tm = proseSource.match(/top notes?\s*(?:are|is)\s*([^;.\n]+)/i);
    const mm = proseSource.match(/(?:middle|heart) notes?\s*(?:are|is)\s*([^;.\n]+)/i);
    const bm = proseSource.match(/base notes?\s*(?:are|is)\s*([^;.\n]+)/i);
    if (!topNotes.length && tm) topNotes.push(...splitNotes(tm[1]));
    if (!heartNotes.length && mm) heartNotes.push(...splitNotes(mm[1]));
    if (!baseNotes.length && bm) baseNotes.push(...splitNotes(bm[1]));

    if (pyramid && !topNotes.length && !heartNotes.length && !baseNotes.length) {
      pyramid.querySelectorAll('a[href*="/notes/"]').forEach(a => {
        const txt = readNoteText(a);
        if (txt && txt.length >= 2 && txt.length <= 40 && !heartNotes.includes(txt)) {
          heartNotes.push(txt);
        }
      });
    }

    // Shared vote-number helper: parses compact numbers ("2.1k" -> 2100, "2k" -> 2000, "1.5m" -> 1500000, "5,467" -> 5467)
    // and stays immune to no-space textContent concatenation (e.g. "winter374", "spring2.1k", "long lasting1.4k")
    const parseCompactNumber = (raw) => {
      const s = clean(raw).replace(/,/g, '').toLowerCase();
      const m = s.match(/^(\d+(?:\.\d+)?)\s*([km])?$/i);
      if (!m) return null;
      let n = parseFloat(m[1]);
      if (isNaN(n)) return null;
      if (m[2] === 'k') n *= 1000;
      else if (m[2] === 'm') n *= 1000000;
      return Math.round(n);
    };

    const extractVoteNumber = (container) => {
      if (!container) return null;
      const tab = container.querySelector('.tabular-nums');
      if (tab) {
        const parsed = parseCompactNumber(tab.textContent);
        if (parsed !== null) return parsed;
      }
      const leaves = Array.from(container.querySelectorAll('span, div, td, b, strong, small, p'))
        .filter(n => n.children.length === 0);
      for (let i = leaves.length - 1; i >= 0; i--) {
        const parsed = parseCompactNumber(leaves[i].textContent);
        if (parsed !== null) return parsed;
      }
      const m = clean(container.textContent).match(/(\d+(?:[.,]\d+)?\s*[km]?)\s*$/i);
      return m ? parseCompactNumber(m[1]) : null;
    };

    const readBarPct = (container) => {
      if (!container) return null;
      const hFull = container.querySelector('.h-full[style*="width"]');
      if (hFull) {
        const wm = (hFull.getAttribute('style') || '').match(/width:\s*([\d.]+)%/i);
        if (wm) return Math.max(0.05, Math.min(1.0, parseFloat(wm[1]) / 100.0));
      }
      const styledBars = Array.from(container.querySelectorAll('[style*="width"]'));
      const leafBars = styledBars.filter(b => !b.querySelector('[style*="width"]'));
      const candidates = leafBars.length ? leafBars : styledBars;
      for (let i = candidates.length - 1; i >= 0; i--) {
        const wm = (candidates[i].getAttribute('style') || '').match(/width:\s*([\d.]+)%/i);
        if (wm) {
          const v = parseFloat(wm[1]) / 100.0;
          if (v >= 0 && v <= 1.0) return Math.max(0.05, Math.min(1.0, v));
        }
      }
      return null;
    };

    // 6. REAL Seasons & Day/Night from Fragrantica's "When To Wear" widget
    const wearKeyMap = {
      'winter': 'winter', 'الشتاء': 'winter',
      'spring': 'spring', 'الربيع': 'spring',
      'summer': 'summer', 'الصيف': 'summer',
      'fall': 'fall', 'autumn': 'fall', 'الخريف': 'fall',
      'day': 'day', 'نهار': 'day', 'النهار': 'day',
      'night': 'night', 'ليل': 'night', 'الليل': 'night',
    };

    let seasons = { winter: null, spring: null, summer: null, fall: null };
    let dayScore = null;
    let nightScore = null;

    // A) PRIMARY (exact Fragrantica 2026 markup): .tw-rating-card "When To Wear" -> each .flex-col column
    const twCards = Array.from(document.querySelectorAll('.tw-rating-card'));
    const wearCard = twCards.find(c => {
      const hdr = c.querySelector('.tw-rating-card-label, .tw-rating-card-header');
      const ht = clean(hdr ? hdr.textContent : c.textContent).toLowerCase();
      return /when to wear|أوقات الاستخدام|متى/.test(ht) ||
        (ht.includes('winter') && ht.includes('spring') && ht.includes('summer') && ht.includes('fall'));
    });

    const applyWearMap = (map) => {
      const keys = Object.keys(map);
      if (keys.length < 4) return false;
      // Prefer Fragrantica's exact unrounded CSS bar percentages when present & non-uniform
      // (avoids rounding loss on compact labels like "2.1k", "2k", "2.2k"), with compact-number vote fallback!
      const pcts = keys.map(k => map[k].pct).filter(p => p !== null && p >= 0);
      const hasDistinctPcts = pcts.length >= 4 && (Math.max(...pcts) - Math.min(...pcts)) >= 0.02;
      const vs = keys.map(k => map[k].votes).filter(v => v !== null && v >= 0);
      const mx = vs.length >= 2 ? Math.max(...vs, 1) : 0;
      const val = (k) => {
        const it = map[k];
        if (!it) return null;
        if (hasDistinctPcts && it.pct !== null) {
          return Number(Math.max(0.05, Math.min(1, it.pct)).toFixed(2));
        }
        if (mx > 0 && it.votes !== null) {
          return Number(Math.max(0.05, Math.min(1, it.votes / mx)).toFixed(2));
        }
        if (it.pct !== null) {
          return Number(Math.max(0.05, Math.min(1, it.pct)).toFixed(2));
        }
        return null;
      };
      seasons = { winter: val('winter'), spring: val('spring'), summer: val('summer'), fall: val('fall') };
      dayScore = val('day');
      nightScore = val('night');
      return true;
    };

    let wearParsed = false;
    if (wearCard) {
      const map = {};
      wearCard.querySelectorAll('.flex-col').forEach(col => {
        const labelSpan = Array.from(col.querySelectorAll('span')).find(s =>
          s.children.length === 0 && Object.prototype.hasOwnProperty.call(wearKeyMap, clean(s.textContent).toLowerCase())
        );
        if (!labelSpan) return;
        const key = wearKeyMap[clean(labelSpan.textContent).toLowerCase()];
        map[key] = { votes: extractVoteNumber(col), pct: readBarPct(col) };
      });
      wearParsed = applyWearMap(map);
    }

    // B) FALLBACK (classic Fragrantica or alternative layout): isolated column lookup without \b textContent bug
    if (!wearParsed) {
      const candidates = Array.from(document.querySelectorAll('div, section')).filter(el => {
        const t = clean(el.textContent).toLowerCase();
        return t.length < 600 &&
          t.includes('winter') && t.includes('spring') && t.includes('summer') &&
          t.includes('fall') && t.includes('day') && t.includes('night');
      });
      candidates.sort((a, b) => a.textContent.length - b.textContent.length);
      const wearRoot = candidates[0] || null;
      if (wearRoot) {
        const map = {};
        const labelLeaves = Array.from(wearRoot.querySelectorAll('span, div, p, b, small')).filter(el =>
          el.children.length === 0 && Object.prototype.hasOwnProperty.call(wearKeyMap, clean(el.textContent).toLowerCase())
        );
        labelLeaves.forEach(labelEl => {
          const key = wearKeyMap[clean(labelEl.textContent).toLowerCase()];
          if (map[key]) return;
          let col = labelEl;
          for (let step = 0; step < 5 && col.parentElement && col.parentElement !== wearRoot; step++) {
            const distinctKeys = new Set(
              Array.from(col.parentElement.querySelectorAll('span, div, p, b, small'))
                .filter(n => n.children.length === 0 && Object.prototype.hasOwnProperty.call(wearKeyMap, clean(n.textContent).toLowerCase()))
                .map(n => wearKeyMap[clean(n.textContent).toLowerCase()])
            );
            if (distinctKeys.size > 1) break;
            col = col.parentElement;
          }
          map[key] = { votes: extractVoteNumber(col), pct: readBarPct(col) };
        });
        applyWearMap(map);
      }
    }

    // Sanity guard: if all six bars came back identical (false-positive), return nulls so smart fallback runs!
    const allSix = [seasons.winter, seasons.spring, seasons.summer, seasons.fall, dayScore, nightScore];
    if (allSix.every(v => v !== null) && allSix.every(v => Math.abs(v - allSix[0]) < 0.01)) {
      seasons = { winter: null, spring: null, summer: null, fall: null };
      dayScore = null;
      nightScore = null;
    }

    // 7. REAL Longevity & Sillage weighted community scores (1.0 - 5.0)
    // Scoped to each metric's own card/section so "moderate" NEVER collides between Longevity & Sillage!
    const findPerfCard = (titleRe, requiredWords) => {
      const twMatch = twCards.find(c => {
        const hdr = c.querySelector('.tw-rating-card-label, .tw-rating-card-header');
        return hdr && titleRe.test(clean(hdr.textContent));
      });
      if (twMatch) return twMatch;
      const blocks = Array.from(document.querySelectorAll('div, section, table')).filter(el => {
        const t = clean(el.textContent).toLowerCase();
        return t.length < 1800 && requiredWords.every(w => t.includes(w));
      });
      if (blocks.length) {
        blocks.sort((a, b) => a.textContent.length - b.textContent.length);
        return blocks[0];
      }
      return null;
    };

    const computeWeightedInCard = (card, pairs) => {
      if (!card) return null;
      const tierLabels = new Set(pairs.flatMap(([, words]) => words));
      const leafLabels = Array.from(card.querySelectorAll('span, div, td, p, b, small')).filter(el =>
        el.children.length === 0 && tierLabels.has(clean(el.textContent).toLowerCase())
      );
      let totalWeightMass = 0;
      let weightedSum = 0;
      let usedVotes = false;

      pairs.forEach(([weight, words]) => {
        const labelEl = leafLabels.find(el => words.includes(clean(el.textContent).toLowerCase()));
        if (!labelEl) return;
        let row = labelEl;
        for (let step = 0; step < 5 && row.parentElement && row.parentElement !== card; step++) {
          const matchingLeaves = Array.from(row.parentElement.querySelectorAll('span, div, td, p, b, small'))
            .filter(n => n.children.length === 0 && tierLabels.has(clean(n.textContent).toLowerCase()));
          if (matchingLeaves.length > 1) break;
          row = row.parentElement;
        }
        const votes = extractVoteNumber(row);
        if (votes !== null && votes >= 0) {
          usedVotes = true;
          totalWeightMass += votes;
          weightedSum += votes * weight;
        } else if (!usedVotes) {
          const pct = readBarPct(row);
          if (pct !== null) {
            totalWeightMass += pct;
            weightedSum += pct * weight;
          }
        }
      });

      if (usedVotes ? totalWeightMass < 3 : totalWeightMass < 0.2) return null;
      return Number((weightedSum / totalWeightMass).toFixed(2));
    };

    const longevityCard = findPerfCard(/longevity|ثبات/i, ['very weak', 'eternal']);
    const sillageCard = findPerfCard(/sillage|فوحان/i, ['intimate', 'enormous']);

    const longevity = computeWeightedInCard(longevityCard, [
      [1.0, ['very weak']],
      [2.0, ['weak']],
      [3.2, ['moderate']],
      [4.3, ['long lasting']],
      [5.0, ['eternal']],
    ]);

    const sillage = computeWeightedInCard(sillageCard, [
      [1.5, ['intimate']],
      [3.0, ['moderate']],
      [4.2, ['strong']],
      [5.0, ['enormous']],
    ]);

    const dedup = (arr) => [...new Set(arr)];
    return JSON.stringify({
      ok: true,
      name,
      brand,
      concentration,
      url,
      imageUrl,
      topNotes: dedup(topNotes),
      heartNotes: dedup(heartNotes),
      baseNotes: dedup(baseNotes),
      accords: accords.slice(0, 10),
      seasons,
      dayScore,
      nightScore,
      longevity,
      sillage,
    });
  } catch (e) {
    return JSON.stringify({ ok: false, error: String(e) });
  }
})();
''';

  Future<String?> _tryDownloadBottleImage(String imageUrl) async {
    if (imageUrl.isEmpty || !imageUrl.startsWith('http')) return null;
    try {
      final uri = Uri.tryParse(imageUrl);
      if (uri == null) return null;
      final res = await http.get(
        uri,
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
          'Referer': 'https://www.fragrantica.com/',
        },
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.bodyBytes.length > 2000) {
        return await platform_img.saveBytesToLocalFile(
          res.bodyBytes,
          'bottle_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
      }
    } catch (_) {
      // Silently fall back to custom luxury bottle art
    }
    return null;
  }

  Future<Map<String, dynamic>> _runDomExtractor() async {
    final rawResult =
        await _controller!.runJavaScriptReturningResult(_domExtractorJs);
    String jsonStr = rawResult.toString();
    if (jsonStr.startsWith('"') && jsonStr.endsWith('"')) {
      jsonStr = jsonDecode(jsonStr) as String;
    }
    return jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  Future<void> _importCurrentPage() async {
    final strings = AppStateScope.of(context).strings;
    if (_controller == null) return;
    setState(() => _isExtracting = true);
    try {
      var map = await _runDomExtractor();
      if (map['ok'] != true) {
        throw Exception(map['error'] ?? 'Extraction failed');
      }

      // Fragrantica 2026 lazy-loads Longevity & Sillage voting cards on scroll.
      // If they haven't hydrated yet, briefly scroll past the pyramid so Vue mounts them, then re-read!
      if (map['longevity'] == null || map['sillage'] == null) {
        try {
          await _controller.runJavaScript(r'''
            (() => {
              window.__scentoraPrevY = window.scrollY || 0;
              const anchor = document.querySelector('.reviewstrigger') || document.querySelector('#pyramid');
              if (anchor) {
                anchor.scrollIntoView({ behavior: 'instant', block: 'center' });
                window.scrollBy(0, 450);
              } else {
                window.scrollTo(0, Math.floor(document.body.scrollHeight * 0.55));
              }
            })();
          ''');
          await Future.delayed(const Duration(milliseconds: 900));
          final retryMap = await _runDomExtractor();
          await _controller.runJavaScript(
            'window.scrollTo(0, window.__scentoraPrevY || 0);',
          );
          if (retryMap['ok'] == true) {
            if (map['longevity'] == null && retryMap['longevity'] != null) {
              map['longevity'] = retryMap['longevity'];
            }
            if (map['sillage'] == null && retryMap['sillage'] != null) {
              map['sillage'] = retryMap['sillage'];
            }
          }
        } catch (_) {}
      }

      final name = (map['name'] as String? ?? '').trim();
      final brand = (map['brand'] as String? ?? '').trim();
      final conc = (map['concentration'] as String? ?? 'EDP').trim();
      final url = (map['url'] as String? ?? _currentUrl).trim();
      final imageUrl = (map['imageUrl'] as String? ?? '').trim();
      final top = ((map['topNotes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList();
      final heart = ((map['heartNotes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList();
      final base = ((map['baseNotes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList();
      final accords = ((map['accords'] as List<dynamic>?) ?? [])
          .map((e) => AccordItem.fromJson(e as Map<String, dynamic>))
          .toList();

      if (name.isEmpty && top.isEmpty && heart.isEmpty && base.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(strings.t(
                'Open a specific perfume page on Fragrantica first, then tap Import!',
                'افتحي صفحة عطر معين على فراغرانتيكا الأول وبعدها اضغطي استيراد!',
              )),
            ),
          );
        }
        return;
      }

      final inferredAccords = accords.isNotEmpty
          ? accords
          : PerfumeParser.inferAccordsFromNotes(
              topNotes: top,
              heartNotes: heart,
              baseNotes: base,
              extraText: name,
            );
      final finalAccords = inferredAccords.isNotEmpty
          ? inferredAccords
          : const [AccordItem(name: 'Sweet', intensity: 0.85)];

      // Use only the TOP 3 dominant accords so secondary accords (e.g. #4 sweet in a fresh floral)
      // don't misclassify bright summer scents as heavy warm winter scents!
      final topAcc = finalAccords.take(3).map((a) => a.name.toLowerCase()).toList();
      final isFresh = topAcc.any((a) =>
          a.contains('citrus') ||
          a.contains('fresh') ||
          a.contains('aquatic') ||
          a.contains('green') ||
          a.contains('ozonic') ||
          a.contains('marine'));
      final isWarm = !isFresh &&
          topAcc.any((a) =>
              a.contains('vanilla') ||
              a.contains('amber') ||
              a.contains('oud') ||
              a.contains('warm spicy') ||
              a.contains('leather') ||
              a.contains('tobacco') ||
              a.contains('smoky') ||
              a.contains('gourmand') ||
              a.contains('sweet'));

      // Use REAL Fragrantica season/time/performance votes when extracted; fallback smoothly otherwise
      final seasonsRaw = map['seasons'] as Map<String, dynamic>?;
      final springVal = (seasonsRaw?['spring'] as num?)?.toDouble() ??
          (isFresh ? 0.88 : 0.65);
      final summerVal = (seasonsRaw?['summer'] as num?)?.toDouble() ??
          (isFresh ? 0.92 : (isWarm ? 0.25 : 0.55));
      final fallVal = (seasonsRaw?['fall'] as num?)?.toDouble() ??
          (isWarm ? 0.92 : 0.65);
      final winterVal = (seasonsRaw?['winter'] as num?)?.toDouble() ??
          (isWarm ? 0.95 : (isFresh ? 0.22 : 0.55));

      final dayVal = (map['dayScore'] as num?)?.toDouble() ??
          (isFresh ? 0.90 : (isWarm ? 0.45 : 0.72));
      final nightVal = (map['nightScore'] as num?)?.toDouble() ??
          (isWarm ? 0.90 : (isFresh ? 0.40 : 0.68));

      final isHeavyConc =
          conc == 'Extrait de Parfum' || conc == 'Parfum' || conc == 'Elixir';
      final isLightConc = conc == 'Cologne' || conc == 'Body Mist';
      final defaultLongevity = isHeavyConc
          ? 4.4
          : isLightConc
              ? 2.5
              : (conc == 'EDT'
                  ? (isWarm ? 3.5 : 3.0)
                  : (isWarm || winterVal > summerVal + 0.25 ? 4.1 : 3.5));
      final defaultSillage = isHeavyConc
          ? 4.0
          : isLightConc
              ? 2.4
              : (conc == 'EDT'
                  ? (isWarm ? 3.3 : 2.9)
                  : (isWarm || winterVal > summerVal + 0.25 ? 3.8 : 3.2));

      final longevityVal =
          ((map['longevity'] as num?)?.toDouble() ?? defaultLongevity)
              .clamp(1.0, 5.0);
      final sillageVal =
          ((map['sillage'] as num?)?.toDouble() ?? defaultSillage)
              .clamp(1.0, 5.0);

      final cats = <String>[];
      if (winterVal >= 0.7) cats.add('cat_winter');
      if (summerVal >= 0.7) cats.add('cat_summer');
      if (nightVal >= 0.7) cats.add('cat_evening');
      if (dayVal >= 0.7) cats.addAll(['cat_work', 'cat_daily']);
      if (cats.isEmpty) cats.add('cat_daily');

      final localImagePath = await _tryDownloadBottleImage(imageUrl);

      final imported = Perfume(
        id: '',
        name: name,
        brand: brand,
        concentration: conc,
        topNotes: top,
        heartNotes: heart,
        baseNotes: base,
        accords: finalAccords,
        seasons: SeasonSuitability(
          spring: springVal.clamp(0.05, 1.0),
          summer: summerVal.clamp(0.05, 1.0),
          fall: fallVal.clamp(0.05, 1.0),
          winter: winterVal.clamp(0.05, 1.0),
        ),
        dayScore: dayVal.clamp(0.05, 1.0),
        nightScore: nightVal.clamp(0.05, 1.0),
        longevity: longevityVal,
        sillage: sillageVal,
        categoryIds: cats.toSet().toList(),
        fragranticaUrl: url,
        imagePath: localImagePath,
        createdAt: DateTime.now(),
      );

      if (mounted) Navigator.pop(context, imported);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExtracting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStateScope.of(context).strings;
    final theme = Theme.of(context);

    if (kIsWeb || _controller == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(strings.t('Browse Fragrantica', 'تصفّح فراغرانتيكا')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.phone_android_rounded, size: 52, color: theme.colorScheme.primary),
                const SizedBox(height: 14),
                Text(
                  strings.t(
                    'In-App Fragrantica WebView runs natively on Android APK!',
                    'متصفح فراغرانتيكا المدمج بيشتغل مباشرة على تطبيق الموبايل (APK)!',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  strings.t(
                    'In this browser preview, use the 23,800+ Offline DB search, AI Search, or open Fragrantica in a new tab.',
                    'في معاينة المتصفح هنا، استخدمي البحث الأوفلاين (+23,800 عطر) أو AI Search أو افتحي فراغرانتيكا في تبويب جديد.',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(_currentUrl);
                    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(strings.t('Open Fragrantica in New Tab', 'افتحي فراغرانتيكا في تبويب جديد')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.t('Browse Fragrantica', 'تصفّح فراغرانتيكا'),
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              if (await _controller.canGoBack()) await _controller.goBack();
            },
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          IconButton(
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress / 100.0),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(top: BorderSide(color: theme.colorScheme.outline)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isOnPerfumePage
                    ? strings.t(
                        'Perfume page detected! Tap below to import notes, accords, seasons & bottle photo.',
                        'تم التعرف على صفحة العطر! اضغطي تحت لاستيراد النوتس والأكوردز والمواسم وصورة الإزازة.',
                      )
                    : strings.t(
                        'Search & open any perfume page on Fragrantica, then tap Import.',
                        'ابحثي وافتحي صفحة أي عطر على فراغرانتيكا، وبعدها اضغطي استيراد.',
                      ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: _isExtracting ? null : _importCurrentPage,
                  icon: _isExtracting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_done_rounded),
                  label: Text(
                    strings.t(
                      '✨ Import This Perfume',
                      '✨ استيراد العطر ده',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
