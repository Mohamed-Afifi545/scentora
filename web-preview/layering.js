// Sillage Smart Layering Engine (Web Preview — matches Flutter LayeringEngine 1:1)

const HARMONY_RULES = [
  {
    a: 'vanilla', b: 'oud', bonus: 18,
    tagEn: 'Velvet Oud Gourmand', tagAr: 'عود فانيليا مخملي',
    reasonEn: 'Creamy vanilla softens the smoky depth of oud into a rich, opulent trail.',
    reasonAr: 'الفانيليا الكريمية بتنعّم عمق العود وتدّي أثر فخم ودافي جداً.',
  },
  {
    a: 'rose', b: 'oud', bonus: 20,
    tagEn: 'Royal Rose & Oud', tagAr: 'ورد وعود ملكي',
    reasonEn: 'The classic Middle Eastern signature: luminous rose lifted over dark resinous oud.',
    reasonAr: 'الكومبو الشرقي الملكي الكلاسيكي: الورد المشرق فوق عمق العود الفخم.',
  },
  {
    a: 'vanilla', b: 'amber', bonus: 17,
    tagEn: 'Golden Amber Warmth', tagAr: 'دفء العنبر والفانيليا',
    reasonEn: 'Amber resins amplify vanilla sweetness while adding long-lasting golden depth.',
    reasonAr: 'العنبر بيقوي ثبات الفانيليا ويدّيها عمق دهبي دافي وثابت.',
  },
  {
    a: 'vanilla', b: 'woody', bonus: 16,
    tagEn: 'Creamy Woods', tagAr: 'أخشاب كريمية',
    reasonEn: 'Dry cedar and sandalwood balance sweet vanilla for a smooth, sophisticated dry-down.',
    reasonAr: 'الأخشاب الجافة بتوازن حلاوة الفانيليا وتدّي نهاية ناعمة وشيك.',
  },
  {
    a: 'citrus', b: 'woody', bonus: 17,
    tagEn: 'Crisp Citrus Woods', tagAr: 'انتعاش الحمضيات والأخشاب',
    reasonEn: 'Bright citrus sparks lift grounding woody notes, adding freshness and structure.',
    reasonAr: 'الحمضيات المنعشة بتفتّح الأخشاب وتدّي توازن فخم بين الانتعاش والثبات.',
  },
  {
    a: 'floral', b: 'musk', bonus: 17,
    tagEn: 'Second-Skin Floral', tagAr: 'زهور ومسك ناعم',
    reasonEn: 'Clean white musk wraps floral petals in a soft, airy, skin-like aura.',
    reasonAr: 'المسك النضيف بيلف الزهور في هالة ناعمة وثابتة جداً.',
  },
  {
    a: 'rose', b: 'vanilla', bonus: 16,
    tagEn: 'Candied Rose Velvet', tagAr: 'ورد وفانيليا ناعمة',
    reasonEn: 'Sweet vanilla rounds out fresh rose petals into a romantic, addictive signature.',
    reasonAr: 'الفانيليا بتحوّل الورد لريحة رومانسية دافية وجذابة جداً.',
  },
  {
    a: 'fruity', b: 'vanilla', bonus: 15,
    tagEn: 'Juicy Gourmand', tagAr: 'فاكهة وفانيليا دافية',
    reasonEn: 'Sparkling fruit top notes brighten creamy vanilla so it stays playful yet cozy.',
    reasonAr: 'الفواكه المنعشة بتخلي الفانيليا حيوية ومش تقيلة بزيادة.',
  },
  {
    a: 'warm spicy', b: 'vanilla', bonus: 18,
    tagEn: 'Spiced Amber Elixir', tagAr: 'توابل دافية وفانيليا',
    reasonEn: 'Warm spices like cinnamon and saffron ignite vanilla for an unforgettable evening aura.',
    reasonAr: 'التوابل الدافية زي القرفة والزعفران بتبرز الفانيليا وتدّي فوحان سهرة رهيب.',
  },
  {
    a: 'white floral', b: 'amber', bonus: 16,
    tagEn: 'Luminous Amber Floral', tagAr: 'زهور بيضاء وعنبر',
    reasonEn: 'Radiant jasmine and orange blossom glow beautifully over warm amber undertones.',
    reasonAr: 'الياسمين وزهر البرتقال بيلمعوا فوق قاعدة العنبر الدافية بشكل راقي جداً.',
  },
  {
    a: 'aromatic', b: 'citrus', bonus: 15,
    tagEn: 'Breezy Aromatic Fresh', tagAr: 'انتعاش أروماتيك وحمضيات',
    reasonEn: 'Crisp herbs and citrus create a clean, effortless daytime signature.',
    reasonAr: 'الأعشاب العطرية مع الحمضيات بتعمل ريحة صباحية نضيفة ومنعشة جداً.',
  },
  {
    a: 'coffee', b: 'vanilla', bonus: 18,
    tagEn: 'Velvet Espresso Gourmand', tagAr: 'قهوة وفانيليا مخملية',
    reasonEn: 'Roasted coffee notes melt into creamy vanilla for a rich café-gourmand combo.',
    reasonAr: 'القهوة المحمصة بتندمج مع الفانيليا وتعمل كومبو شتوي دافي وجذاب.',
  },
  {
    a: 'woody', b: 'amber', bonus: 15,
    tagEn: 'Resinous Woods', tagAr: 'أخشاب وعنبر فخم',
    reasonEn: 'Warm amber and structured woods build a deeply luxurious, long-lasting trail.',
    reasonAr: 'العنبر مع الأخشاب بيعملوا قاعدة فخمة جداً وثابتة لساعات طويلة.',
  },
  {
    a: 'rose', b: 'woody', bonus: 15,
    tagEn: 'Modern Woody Rose', tagAr: 'ورد وأخشاب عصرية',
    reasonEn: 'Crisp cedar and cashmeran modernize classic rose for chic day-to-night wear.',
    reasonAr: 'الأخشاب بتدّي الورد لمسة عصرية شيك تنفع للنهار والليل.',
  },
];

function getAllNotes(p) {
  return [...(p.topNotes || []), ...(p.heartNotes || []), ...(p.baseNotes || [])];
}

function getScentWeight(p) {
  let w = ((p.longevity || 3.5) / 5) * 0.4 + ((p.sillage || 3.0) / 5) * 0.3;
  const heavy = ['oud', 'amber', 'leather', 'smoky', 'balsamic', 'warm spicy', 'vanilla', 'sweet', 'woody', 'patchouli', 'tobacco', 'gourmand', 'boozy'];
  const light = ['citrus', 'fresh', 'aquatic', 'ozonic', 'green', 'fresh spicy', 'aromatic', 'marine'];
  (p.accords || []).slice(0, 3).forEach((acc, i) => {
    const a = acc.name.toLowerCase();
    const f = i === 0 ? 0.16 : 0.08;
    if (heavy.some(h => a.includes(h))) w += f;
    if (light.some(l => a.includes(l))) w -= f;
  });
  return Math.max(0.1, Math.min(1.0, w));
}

function evaluatePair(p1, p2) {
  const firstSpray = getScentWeight(p1) >= getScentWeight(p2) ? p1 : p2;
  const secondSpray = firstSpray === p1 ? p2 : p1;
  let score = 58;

  const notes1 = new Set(getAllNotes(p1).map(n => n.toLowerCase().trim()));
  const sharedNotes = [];
  for (const n of getAllNotes(p2)) {
    const low = n.toLowerCase().trim();
    const match = notes1.has(low) || [...notes1].some(n1 => (n1.length > 3 && low.includes(n1)) || (low.length > 3 && n1.includes(low)));
    if (match && !sharedNotes.some(s => s.toLowerCase() === low)) sharedNotes.push(n);
  }
  score += Math.min(20, sharedNotes.length * 6.5);

  const acc1 = (p1.accords || []).slice(0, 4).map(a => a.name.toLowerCase());
  const acc2 = (p2.accords || []).slice(0, 4).map(a => a.name.toLowerCase());
  let bestRule = null;
  for (const r of HARMONY_RULES) {
    const fwd = acc1.some(a => a.includes(r.a)) && acc2.some(b => b.includes(r.b));
    const rev = acc1.some(a => a.includes(r.b)) && acc2.some(b => b.includes(r.a));
    if ((fwd || rev) && (!bestRule || r.bonus > bestRule.bonus)) bestRule = r;
  }
  if (bestRule) score += bestRule.bonus;

  const diff = Math.abs(getScentWeight(firstSpray) - getScentWeight(secondSpray));
  if (diff >= 0.15 && diff <= 0.55) score += 8;

  const hasAq = [...acc1, ...acc2].some(a => a.includes('aquatic'));
  const hasOud = [...acc1, ...acc2].some(a => a.includes('oud') || a.includes('tobacco'));
  if (hasAq && hasOud) score -= 16;

  const finalScore = Math.max(52, Math.min(99, Math.round(score)));
  const p1Primary = (firstSpray.accords?.[0]?.name) || 'Woody';
  const p2Primary = (secondSpray.accords?.[0]?.name) || 'Floral';

  const bridgeEn = sharedNotes.length ? ` Shared bridge notes (${sharedNotes.slice(0, 3).join(', ')}) blend them seamlessly.` : '';
  const bridgeAr = sharedNotes.length ? ` وجود نوتات مشتركة (${sharedNotes.slice(0, 3).join('، ')}) بيخليهم يندمجوا بنعومة.` : '';

  const avgNight = ((firstSpray.nightScore || 0.5) + (secondSpray.nightScore || 0.5)) / 2;
  const avgDay = ((firstSpray.dayScore || 0.5) + (secondSpray.dayScore || 0.5)) / 2;
  const avgWinter = ((firstSpray.seasons?.winter || 0.5) + (secondSpray.seasons?.winter || 0.5)) / 2;
  const avgSummer = ((firstSpray.seasons?.summer || 0.5) + (secondSpray.seasons?.summer || 0.5)) / 2;

  let occEn = 'Versatile Day-to-Night', occAr = 'متنوع للنهار والليل';
  if (avgNight > avgDay + 0.18) {
    occEn = avgWinter > 0.65 ? 'Evening & Winter Nights' : 'Evening & Date Night';
    occAr = avgWinter > 0.65 ? 'سهرات وليالي الشتاء' : 'سهرة وخروجة مسائية';
  } else if (avgDay > avgNight + 0.18) {
    occEn = avgSummer > 0.65 ? 'Work & Sunny Daytime' : 'Office & Everyday Chic';
    occAr = avgSummer > 0.65 ? 'الشغل والنهار الصيفي' : 'الشغل والاستخدام اليومي';
  }

  return {
    firstSpray,
    secondSpray,
    score: finalScore,
    sharedNotes,
    harmonyTagEn: bestRule ? bestRule.tagEn : (sharedNotes.length ? 'Shared-Note Bridge' : 'Balanced Contrast'),
    harmonyTagAr: bestRule ? bestRule.tagAr : (sharedNotes.length ? 'ترابط بنوتات مشتركة' : 'توازن متناغم'),
    reasonEn: (bestRule ? bestRule.reasonEn : `${p1Primary} depth anchors ${p2Primary} brightness for a bespoke layered trail.`) + bridgeEn,
    reasonAr: (bestRule ? bestRule.reasonAr : `عمق ${p1Primary} بيثبّت إشراقة ${p2Primary} ويدّي ريحة مميزة ومختلفة.`) + bridgeAr,
    sprayTipEn: `Apply 2 sprays of ${firstSpray.name} first on pulse points, wait 30s, then mist 1–2 sprays of ${secondSpray.name} over it.`,
    sprayTipAr: `رشّي رشتين من ${firstSpray.name} الأول على أماكن النبض، استني 30 ثانية، وبعدها رشّة أو اتنين من ${secondSpray.name} فوقه.`,
    occEn,
    occAr,
  };
}

function recommendFor(target, wardrobe, limit = 6) {
  return wardrobe
    .filter(p => p.id !== target.id)
    .map(other => evaluatePair(target, other))
    .sort((a, b) => b.score - a.score)
    .slice(0, limit);
}

function discoverTopPairs(wardrobe, limit = 12) {
  const pairs = [];
  for (let i = 0; i < wardrobe.length; i++) {
    for (let j = i + 1; j < wardrobe.length; j++) {
      pairs.push(evaluatePair(wardrobe[i], wardrobe[j]));
    }
  }
  return pairs.sort((a, b) => b.score - a.score).slice(0, limit);
}
