import 'scent_translator.dart';

class NoteGuideInfo {
  final String emoji;
  final String familyEn;
  final String familyAr;
  final String smellEn;
  final String smellAr;
  final String pairsEn;
  final String pairsAr;

  const NoteGuideInfo({
    required this.emoji,
    required this.familyEn,
    required this.familyAr,
    required this.smellEn,
    required this.smellAr,
    required this.pairsEn,
    required this.pairsAr,
  });

  String family(bool isArabic) => isArabic ? familyAr : familyEn;
  String smell(bool isArabic) => isArabic ? smellAr : smellEn;
  String pairs(bool isArabic) => isArabic ? pairsAr : pairsEn;
}

class NoteGuideData {
  static const Map<String, NoteGuideInfo> _entries = {
    'vanilla': NoteGuideInfo(
      emoji: '🍦',
      familyEn: 'Gourmand & Sweet',
      familyAr: 'غورماند وحلو دافي',
      smellEn: 'Creamy, warm, cozy, and slightly balsamic sweetness that wraps any perfume like silk.',
      smellAr: 'ريحة كريمية دافية وحلوة بنعومة حريرية بتدي إحساس بالراحة والفخامة وتطوّل ثبات العطر.',
      pairsEn: 'Oud, Rose, Amber, Coffee, Spices, Sandalwood',
      pairsAr: 'العود، الورد، العنبر، القهوة، التوابل، خشب الصندل',
    ),
    'oud': NoteGuideInfo(
      emoji: '🪵',
      familyEn: 'Woody & Oriental Resin',
      familyAr: 'أخشاب شرقية فخمة',
      smellEn: 'Deep, rich, smoky-woody resin from agarwood trees — opulent, mystical, and ultra long-lasting.',
      smellAr: 'ريحة خشبية عميقة ومدخّنة فخمة جداً مستخلصة من شجر العود؛ ملكية وثباتها وفوحانها رهيب.',
      pairsEn: 'Turkish Rose, Saffron, Vanilla, Amber, Leather',
      pairsAr: 'الورد التركي، الزعفران، الفانيليا، العنبر، الجلد',
    ),
    'ambergris': NoteGuideInfo(
      emoji: '🌊',
      familyEn: 'Amber & Marine Musk',
      familyAr: 'عنبر وبحري فخم',
      smellEn: 'Warm, subtly salty, mineral-sweet skin aura that lifts projection and makes scents sparkle.',
      smellAr: 'هالة دافية مع لمسة مالحة معدنية راقية جداً بتقوي فوحان العطر وتخليه يلمع على البشرة.',
      pairsEn: 'Saffron, Cedar, Jasmine, Citrus, Vanilla',
      pairsAr: 'الزعفران، خشب الأرز، الياسمين، الحمضيات، الفانيليا',
    ),
    'ambroxan': NoteGuideInfo(
      emoji: '✨',
      familyEn: 'Modern Amber Molecule',
      familyAr: 'جزيء عنبري عصري',
      smellEn: 'Crisp, clean, mineral-woody warmth inspired by ambergris — gives massive sillage and modern freshness.',
      smellAr: 'دفء معدني خشبي نضيف وعصري مستوحى من عنبر الحوت، بيدي فوحان قوي وانتعاش ثابت.',
      pairsEn: 'Bergamot, Lavender, Cedar, Musk, Pink Pepper',
      pairsAr: 'البرغموت، اللافندر، الأرز، المسك، الفلفل الوردي',
    ),
    'cashmeran': NoteGuideInfo(
      emoji: '🧶',
      familyEn: 'Velvet Woody Musk',
      familyAr: 'خشب ومسك مخملي',
      smellEn: 'Cozy cashmere sweater vibe: soft musky woods with a hint of spice and powdery warmth.',
      smellAr: 'إحساس بلوفر كشمير دافي: أخشاب ناعمة مع مسك ولمسة باودرية مريحة جداً على الجلد.',
      pairsEn: 'Rose, Vanilla, Peony, Amber, White Musk',
      pairsAr: 'الورد، الفانيليا، الفاوانيا، العنبر، المسك الأبيض',
    ),
    'iso e super': NoteGuideInfo(
      emoji: '🌬️',
      familyEn: 'Sheer Woody Molecule',
      familyAr: 'جزيء خشبي شفاف',
      smellEn: 'Velvety, airy cedarwood skin-scent that adapts to your skin chemistry and boosts longevity.',
      smellAr: 'ريحة خشب أرز مخملية خفيفة بتتفاعل مع كيمياء بشرتك وتعمل هالة جذابة وتزوّد الثبات.',
      pairsEn: 'Bergamot, Iris, Sandalwood, Musk, Florals',
      pairsAr: 'البرغموت، السوسن، خشب الصندل، المسك، الزهور',
    ),
    'saffron': NoteGuideInfo(
      emoji: '🌺',
      familyEn: 'Luxury Warm Spice',
      familyAr: 'توابل فاخرة دافية',
      smellEn: 'Leathery, honeyed, slightly metallic-sweet red spice — instantly adds niche opulence.',
      smellAr: 'توابل فخمة بلمسة جلدية وعسلية ومعدنية خفيفة بتدي أي عطر طابع نيش ملكي فوراً.',
      pairsEn: 'Rose, Oud, Amberwood, Raspberry, Suede',
      pairsAr: 'الورد، العود، خشب العنبر، التوت، الشامواه',
    ),
    'rose': NoteGuideInfo(
      emoji: '🌹',
      familyEn: 'Classic Floral',
      familyAr: 'زهري كلاسيكي',
      smellEn: 'Romantic, velvety petals ranging from dewy fresh pink rose to jammy rich Turkish rose.',
      smellAr: 'بتلات رومانسية مخملية تتراوح بين الورد الندي المنعش والورد التركي الغني الدافي.',
      pairsEn: 'Oud, Vanilla, Patchouli, Musk, Lychee, Saffron',
      pairsAr: 'العود، الفانيليا، الباتشولي، المسك، الليتشي، الزعفران',
    ),
    'jasmine': NoteGuideInfo(
      emoji: '🤍',
      familyEn: 'White Floral',
      familyAr: 'زهور بيضاء',
      smellEn: 'Luminous, intoxicating, slightly honeyed white petals that bring elegance and radiance.',
      smellAr: 'زهور بيضاء مشرقة وأنثوية بلمسة عسلية ناعمة بتدي إشراقة وفخامة عالية.',
      pairsEn: 'Vanilla, Amber, Orange Blossom, Musk, Sandalwood',
      pairsAr: 'الفانيليا، العنبر، زهر البرتقال، المسك، الصندل',
    ),
    'tuberose': NoteGuideInfo(
      emoji: '🌸',
      familyEn: 'Creamy White Floral',
      familyAr: 'زهور بيضاء كريمية',
      smellEn: 'Bold, creamy, narcotic white floral with buttery-sweet depth that commands attention.',
      smellAr: 'زهرة بيضاء جريئة وكريمية فواحة جداً بعمق دافي وجذاب يلفت الانتباه فوراً.',
      pairsEn: 'Vanilla, Almond, Coconut, Jasmine, Sandalwood',
      pairsAr: 'الفانيليا، اللوز، جوز الهند، الياسمين، الصندل',
    ),
    'orange blossom': NoteGuideInfo(
      emoji: '🌼',
      familyEn: 'Luminous White Floral',
      familyAr: 'زهور بيضاء مشرقة',
      smellEn: 'Sunny, clean, softly sweet floral with a sparkling neroli-citrus glow.',
      smellAr: 'ريحة مشرقة ونضيفة تجمع بين نعومة الزهور البيضاء وإشراقة الحمضيات الحلوة.',
      pairsEn: 'Lavender, Vanilla, Marshmallow, Musk, Bergamot',
      pairsAr: 'اللافندر، الفانيليا، المارشميلو، المسك، البرغموت',
    ),
    'peony': NoteGuideInfo(
      emoji: '🌷',
      familyEn: 'Airy Fresh Floral',
      familyAr: 'زهري ناعم ومنعش',
      smellEn: 'Fresh, dewy, rosy-pink petals lighter and crisper than classic rose — effortless daytime chic.',
      smellAr: 'بتلات وردية ناعمة ومنعشة أخف وأنعم من الورد التقليدي، مثالية للنهار والشغل.',
      pairsEn: 'Raspberry, Pomegranate, White Musk, Yuzu, Lotus',
      pairsAr: 'التوت، الرمان، المسك الأبيض، اليوزو، اللوتس',
    ),
    'bergamot': NoteGuideInfo(
      emoji: '🍋',
      familyEn: 'Sparkling Citrus',
      familyAr: 'حمضيات مشرقة',
      smellEn: 'Zesty, sunny Italian citrus with a refined Earl Grey tea elegance — the king of top notes.',
      smellAr: 'حمضيات إيطالية مشرقة بلمسة شاي راقية، أشهر وأشيك افتتاحية في عالم العطور.',
      pairsEn: 'Vanilla, Lavender, Woods, Rose, White Musk',
      pairsAr: 'الفانيليا، اللافندر، الأخشاب، الورد، المسك الأبيض',
    ),
    'yuzu': NoteGuideInfo(
      emoji: '🍊',
      familyEn: 'Crisp Citrus',
      familyAr: 'حمضيات منعشة',
      smellEn: 'Bright Japanese citrus blending tart grapefruit and sweet mandarin with icy sparkle.',
      smellAr: 'حمضيات يابانية منعشة جداً تجمع بين الجريب فروت واليوسفي مع إحساس مثلج وحيوي.',
      pairsEn: 'Water Notes, Peony, Pomegranate, Musk, Green Tea',
      pairsAr: 'النوتات المائية، الفاوانيا، الرمان، المسك، الشاي الأخضر',
    ),
    'tonka bean': NoteGuideInfo(
      emoji: '🫘',
      familyEn: 'Warm Gourmand & Amber',
      familyAr: 'دافي غورماند وعنبري',
      smellEn: 'Rich blend of vanilla, sweet almond, warm hay, and subtle cinnamon spice.',
      smellAr: 'مزيج غني يجمع بين الفانيليا واللوز الحلو ولمسة قرفة دافية بتدي عمق وثبات رائع.',
      pairsEn: 'Vanilla, Lavender, Tobacco, Cacao, Sandalwood',
      pairsAr: 'الفانيليا، اللافندر، التبغ، الكاكاو، خشب الصندل',
    ),
    'amber': NoteGuideInfo(
      emoji: '🧡',
      familyEn: 'Warm Resinous',
      familyAr: 'راتنجي عنبري دافي',
      smellEn: 'Golden, cozy, honeyed resinous warmth built from benzoin, labdanum, and vanilla.',
      smellAr: 'دفء دهبي عسلي غني بيدي العطر فخامة وثبات لساعات طويلة خصوصاً في الشتاء والليل.',
      pairsEn: 'Vanilla, Oud, Rose, Woody Notes, Spices',
      pairsAr: 'الفانيليا، العود، الورد، الأخشاب، التوابل',
    ),
    'sandalwood': NoteGuideInfo(
      emoji: '🪵',
      familyEn: 'Creamy Woods',
      familyAr: 'أخشاب كريمية',
      smellEn: 'Smooth, milky, serene wood with soft balsamic warmth that comforts and grounds.',
      smellAr: 'خشب ناعم وحليبي هادي بدفء مخملي مريح بيثبّت العطر وينعّم النوتات الحادة.',
      pairsEn: 'Vanilla, Rose, Cardamom, Fig, White Musk',
      pairsAr: 'الفانيليا، الورد، الهيل، التين، المسك الأبيض',
    ),
    'cedar': NoteGuideInfo(
      emoji: '🌲',
      familyEn: 'Dry Crisp Woods',
      familyAr: 'أخشاب جافة راقية',
      smellEn: 'Clean, crisp, slightly pencil-shaving aromatic wood that gives crisp structure.',
      smellAr: 'خشب جاف نضيف وأروماتيك بيدي العطر توازن وشياكة ويمنعه يبقى مسكّر بزيادة.',
      pairsEn: 'Citrus, Rose, Vanilla, Saffron, Musk',
      pairsAr: 'الحمضيات، الورد، الفانيليا، الزعفران، المسك',
    ),
    'patchouli': NoteGuideInfo(
      emoji: '🌿',
      familyEn: 'Earthy Woody',
      familyAr: 'خشبي ترابي غني',
      smellEn: 'Rich, earthy, slightly dark-chocolate herbal depth that supercharges longevity.',
      smellAr: 'عمق عشبي وترابي غني بلمسة شوكولاتة داكنة، من أقوى المثبتات في العطور الفخمة.',
      pairsEn: 'Rose, Vanilla, Citrus, Amber, Coffee',
      pairsAr: 'الورد، الفانيليا، الحمضيات، العنبر، القهوة',
    ),
    'musk': NoteGuideInfo(
      emoji: '☁️',
      familyEn: 'Clean Skin & Sensual',
      familyAr: 'مسك ناعم ونضيف',
      smellEn: 'Soft, pillowy, clean skin-like warmth that binds every layer together effortlessly.',
      smellAr: 'نعومة قطنية نضيفة تشبه ريحة البشرة الهادية، بتربط كل النوتات وتطوّل ثبات العطر.',
      pairsEn: 'Everything — especially Rose, Vanilla, Citrus, Powdery',
      pairsAr: 'يليق مع كل حاجة — خصوصاً الورد، الفانيليا، الحمضيات، والباودري',
    ),
    'iris': NoteGuideInfo(
      emoji: '💜',
      familyEn: 'Powdery Luxury Floral',
      familyAr: 'زهري باودري فاخر',
      smellEn: 'Buttery, velvety, lipstick-powdery elegance — one of the most expensive raw notes in perfumery.',
      smellAr: 'نعومة مخملية باودرية راقية جداً (لمسة ميكب فخم)، من أغلى وأرقى المكونات العطرية.',
      pairsEn: 'Vanilla, Musk, Leather, Violet, Cedar',
      pairsAr: 'الفانيليا، المسك، الجلد، البنفسج، خشب الأرز',
    ),
    'lavender': NoteGuideInfo(
      emoji: '🪻',
      familyEn: 'Aromatic Herbal',
      familyAr: 'أروماتيك عشبي',
      smellEn: 'Crisp, soothing, slightly camphorous purple herb that balances sweet vanilla brilliantly.',
      smellAr: 'عشبة عطرية منعشة ومريحة بتعمل توازن شيك جداً مع الفانيليا وزهر البرتقال.',
      pairsEn: 'Vanilla, Orange Blossom, Tonka Bean, Bergamot',
      pairsAr: 'الفانيليا، زهر البرتقال، التونكا، البرغموت',
    ),
    'marshmallow': NoteGuideInfo(
      emoji: '🍡',
      familyEn: 'Fluffy Gourmand',
      familyAr: 'غورماند حلو خفيف',
      smellEn: 'Fluffy, pillowy, sugary vanilla cloud with airy powdery sweetness.',
      smellAr: 'سحابة حلوة وهشة من الفانيليا والسكر الباودري الناعم، لطيفة وجذابة جداً.',
      pairsEn: 'Strawberry, Orange Blossom, Vanilla, Musk, Raspberry',
      pairsAr: 'الفراولة، زهر البرتقال، الفانيليا، المسك، التوت',
    ),
    'praline': NoteGuideInfo(
      emoji: '🍫',
      familyEn: 'Nutty Sweet Gourmand',
      familyAr: 'غورماند مكسرات وكراميل',
      smellEn: 'Caramelized roasted hazelnuts and melted brown sugar — deliciously rich and cozy.',
      smellAr: 'بندق محمّص مكرمل مع سكر بني دايب، ريحة لذيذة ودافية جداً للشتاء.',
      pairsEn: 'Vanilla, Cinnamon, Coffee, Rose, Amber',
      pairsAr: 'الفانيليا، القرفة، القهوة، الورد، العنبر',
    ),
    'caramel': NoteGuideInfo(
      emoji: '🍮',
      familyEn: 'Sweet Gourmand',
      familyAr: 'غورماند حلو',
      smellEn: 'Warm, buttery burnt-sugar sweetness that creates an addictive dessert trail.',
      smellAr: 'سكر مكرمل دافي بالزبدة بيعمل أثر حلو وجذاب جداً ومليان دفء.',
      pairsEn: 'Vanilla, Sea Salt, Coffee, Tonka Bean, Musk',
      pairsAr: 'الفانيليا، ملح البحر، القهوة، التونكا، المسك',
    ),
    'raspberry': NoteGuideInfo(
      emoji: '🫐',
      familyEn: 'Juicy Red Berry',
      familyAr: 'فواكه وتوت منعش',
      smellEn: 'Tart-sweet ruby berry sparkle that adds playful vibrancy to florals and leather.',
      smellAr: 'توت أحمر حلو وحامض خفيف بيدي حيوية وأنوثة مع الزهور والجلد والعود.',
      pairsEn: 'Rose, Peony, Leather, Saffron, Vanilla',
      pairsAr: 'الورد، الفاوانيا، الجلد، الزعفران، الفانيليا',
    ),
    'cherry': NoteGuideInfo(
      emoji: '🍒',
      familyEn: 'Dark Juicy Fruit',
      familyAr: 'فواكه غنية',
      smellEn: 'Luscious, syrupy, slightly boozy red-black fruit with tempting sweet-tart allure.',
      smellAr: 'كرز غني وحلو بلمسة حامضة خفيفة جذابة جداً ومثالية للسهرات.',
      pairsEn: 'Almond, Vanilla, Tonka Bean, Rose, Leather',
      pairsAr: 'اللوز، الفانيليا، التونكا، الورد، الجلد',
    ),
    'leather': NoteGuideInfo(
      emoji: '🧥',
      familyEn: 'Smoky Luxury Leather',
      familyAr: 'جلد فاخر ومدخّن',
      smellEn: 'Supple, daring, slightly smoky luxury handbag vibe that adds instant edge and depth.',
      smellAr: 'ريحة جلد فاخر جريئة بلمسة مدخّنة راقية بتدي العطر قوة وشخصية مميزة.',
      pairsEn: 'Raspberry, Rose, Saffron, Vanilla, Oud',
      pairsAr: 'التوت، الورد، الزعفران، الفانيليا، العود',
    ),
    'suede': NoteGuideInfo(
      emoji: '🧤',
      familyEn: 'Soft Velvety Leather',
      familyAr: 'شامواه ناعم',
      smellEn: 'Softer, creamier, more wearable cousin of leather with velvety smooth elegance.',
      smellAr: 'أرقى وأنعم من الجلد التقليدي، بلمسة مخملية دافية وسهلة اللبس جداً.',
      pairsEn: 'Rose, Jasmine, Vanilla, Iris, Saffron',
      pairsAr: 'الورد، الياسمين، الفانيليا، السوسن، الزعفران',
    ),
    'coffee': NoteGuideInfo(
      emoji: '☕',
      familyEn: 'Roasted Gourmand',
      familyAr: 'غورماند محمّص',
      smellEn: 'Dark, energizing roasted espresso warmth that cuts through sweet vanilla beautifully.',
      smellAr: 'دفء القهوة المحمّصة الغني اللي بيوازن حلاوة الفانيليا ويدي طابع شتوي شيك.',
      pairsEn: 'Vanilla, Cardamom, Rose, Praline, Caramel',
      pairsAr: 'الفانيليا، الهيل، الورد، البرالين، الكراميل',
    ),
    'cinnamon': NoteGuideInfo(
      emoji: '🪵',
      familyEn: 'Warm Sweet Spice',
      familyAr: 'توابل دافية حلوة',
      smellEn: 'Cozy, spicy-sweet aromatic bark that brings festive warmth and strong projection.',
      smellAr: 'قرفة دافية وحلوة بتدي إحساس شتوي مريح وفوحان قوي جداً.',
      pairsEn: 'Vanilla, Apple, Cognac, Amber, Dates, Praline',
      pairsAr: 'الفانيليا، التفاح، الكونياك، العنبر، التمر، البرالين',
    ),
    'pink pepper': NoteGuideInfo(
      emoji: '🌶️',
      familyEn: 'Sparkling Fresh Spice',
      familyAr: 'توابل مشرقة',
      smellEn: 'Bright, rosy, effervescent pepper sparkle — crisp and modern without harsh heat.',
      smellAr: 'فلفل وردي مشرق بلمسة وردية خفيفة بتفتّح العطر بنشاط من غير حرارة حادة.',
      pairsEn: 'Rose, Pear, Bergamot, Vanilla, Amber',
      pairsAr: 'الورد، الكمثرى، البرغموت، الفانيليا، العنبر',
    ),
    'cardamom': NoteGuideInfo(
      emoji: '🫛',
      familyEn: 'Aromatic Cool-Warm Spice',
      familyAr: 'توابل أروماتيك راقية',
      smellEn: 'Fresh-spicy, slightly sweet herbal pod — sophisticated, seductive, and cozy.',
      smellAr: 'هيل عطري ناعم يجمع بين الانتعاش والدفء، من أرقى التوابل في العطور العصرية.',
      pairsEn: 'Sandalwood, Coffee, Vanilla, Cedar, Citrus',
      pairsAr: 'الصندل، القهوة، الفانيليا، الأرز، الحمضيات',
    ),
    'incense': NoteGuideInfo(
      emoji: '🕯️',
      familyEn: 'Smoky Resinous',
      familyAr: 'بخور وراتنجات',
      smellEn: 'Mystical, meditative smoke of frankincense & sacred resins — serene and deeply lasting.',
      smellAr: 'دخان لبان وبخور روحاني فخم بيدي عمق وغموض وثبات استثنائي.',
      pairsEn: 'Rose, Vanilla, Amber, Oud, Citrus',
      pairsAr: 'الورد، الفانيليا، العنبر، العود، الحمضيات',
    ),
    'sea salt': NoteGuideInfo(
      emoji: '🌊',
      familyEn: 'Breezy Mineral Aquatic',
      familyAr: 'بحري معدني منعش',
      smellEn: 'Crisp ocean breeze and sun-warmed coastal mist — fresh, airy, and effortlessly chic.',
      smellAr: 'نسيم بحر منعش بلمسة مالحة نضيفة، ممتاز للصيف ويوازن حلاوة الفانيليا.',
      pairsEn: 'Sage, Citrus, Vanilla, Coconut, White Musk',
      pairsAr: 'المريمية، الحمضيات، الفانيليا، جوز الهند، المسك الأبيض',
    ),
    'water notes': NoteGuideInfo(
      emoji: '💧',
      familyEn: 'Fresh Aquatic',
      familyAr: 'مائي منعش',
      smellEn: 'Cool, crystal-clear dewy freshness like morning mist or chilled waterfall air.',
      smellAr: 'انتعاش مائي صافي وبارد زي قطرات الندى الصباحي، بيخلي العطور الزهرية خفيفة ومنعشة.',
      pairsEn: 'Yuzu, Peony, Lotus, Citrus, White Musk',
      pairsAr: 'اليوزو، الفاوانيا، اللوتس، الحمضيات، المسك الأبيض',
    ),
    'almond': NoteGuideInfo(
      emoji: '🌰',
      familyEn: 'Creamy Nutty Gourmand',
      familyAr: 'مكسرات وغورماند ناعم',
      smellEn: 'Creamy, slightly bitter-sweet marzipan warmth that adds powdery comfort.',
      smellAr: 'دفء لوزي كريمي بلمسة باودرية مريحة وحلوة بتليق أوي مع الفانيليا والكرز.',
      pairsEn: 'Cherry, Vanilla, Tonka Bean, Tuberose, Heliotrope',
      pairsAr: 'الكرز، الفانيليا، التونكا، مسك الروم، الهيليوتروب',
    ),
    'coconut': NoteGuideInfo(
      emoji: '🥥',
      familyEn: 'Creamy Tropical',
      familyAr: 'استوائي كريمي',
      smellEn: 'Sun-kissed, milky, creamy tropical escape — feels like luxury resort sunshine.',
      smellAr: 'ريحة جوز هند كريمية مشمسة بتدّي إحساس صيفي فاخر ومريح.',
      pairsEn: 'Vanilla, Tiare, Sea Salt, Jasmine, Sandalwood',
      pairsAr: 'الفانيليا، التياري، ملح البحر، الياسمين، الصندل',
    ),
    'pomegranate': NoteGuideInfo(
      emoji: '🍎',
      familyEn: 'Tart Sparkling Fruit',
      familyAr: 'فاكهة مشرقة',
      smellEn: 'Crisp, juicy ruby-red fruit with tangy brightness that energizes florals.',
      smellAr: 'فاكهة رمان مشرقة ومنعشة بحموضة لطيفة بتنشّط افتتاحية العطور الزهرية.',
      pairsEn: 'Peony, Yuzu, Musk, Rose, Amber',
      pairsAr: 'الفاوانيا، اليوزو، المسك، الورد، العنبر',
    ),
  };

  /// Returns curated info for any note, with smart family fallback if not directly listed.
  static NoteGuideInfo lookup(String rawNote) {
    final lower = rawNote.trim().toLowerCase();
    if (_entries.containsKey(lower)) return _entries[lower]!;

    // Partial match against known core notes (e.g. "Madagascar Vanilla" -> vanilla, "White Musk" -> musk)
    for (final entry in _entries.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }

    // Smart family fallback
    if (lower.contains('wood') || lower.contains('birch') || lower.contains('mahogany') || lower.contains('vetiver') || lower.contains('oak')) {
      return const NoteGuideInfo(
        emoji: '🪵',
        familyEn: 'Woody Family',
        familyAr: 'عائلة الأخشاب',
        smellEn: 'Grounding, structured woody note that anchors base layers and extends longevity.',
        smellAr: 'نوتة خشبية راقية بتثبّت قاعدة العطر وتدّيه عمق وأناقة تدوم ساعات.',
        pairsEn: 'Vanilla, Citrus, Rose, Amber, Musk',
        pairsAr: 'الفانيليا، الحمضيات، الورد، العنبر، المسك',
      );
    }
    if (lower.contains('lemon') || lower.contains('orange') || lower.contains('mandarin') || lower.contains('grapefruit') || lower.contains('lime') || lower.contains('citrus')) {
      return const NoteGuideInfo(
        emoji: '🍋',
        familyEn: 'Citrus Family',
        familyAr: 'عائلة الحمضيات',
        smellEn: 'Zesty, uplifting citrus burst that refreshes the opening and shines in daytime heat.',
        smellAr: 'انتعاش حمضي مشرق بيفتّح العطر بطاقة إيجابية ومثالي للنهار والصيف.',
        pairsEn: 'Woods, White Musk, Florals, Mint, Vanilla',
        pairsAr: 'الأخشاب، المسك الأبيض، الزهور، النعناع، الفانيليا',
      );
    }
    if (lower.contains('berry') || lower.contains('peach') || lower.contains('pear') || lower.contains('apple') || lower.contains('plum') || lower.contains('mango') || lower.contains('litchi') || lower.contains('lychee') || lower.contains('fig')) {
      return const NoteGuideInfo(
        emoji: '🍓',
        familyEn: 'Fruity Family',
        familyAr: 'عائلة الفواكه',
        smellEn: 'Juicy, luminous fruit sweetness that adds cheerful charm and modern wearability.',
        smellAr: 'نوتة فاكهية منعشة وحيوية بتدّي العطر بهجة وأنوثة عصرية جذابة.',
        pairsEn: 'Vanilla, Rose, Peony, Musk, Woods',
        pairsAr: 'الفانيليا، الورد، الفاوانيا، المسك، الأخشاب',
      );
    }
    if (lower.contains('flower') || lower.contains('blossom') || lower.contains('lily') || lower.contains('lotus') || lower.contains('magnolia') || lower.contains('orchid') || lower.contains('freesia') || lower.contains('gardenia') || lower.contains('violet')) {
      return const NoteGuideInfo(
        emoji: '🌸',
        familyEn: 'Floral Family',
        familyAr: 'العائلة الزهرية',
        smellEn: 'Graceful, radiant floral heart note bringing softness, elegance, and harmony.',
        smellAr: 'نوتة زهرية ناعمة ومشرقة بتضيف رقة وتناغم لقلب العطر.',
        pairsEn: 'White Musk, Vanilla, Citrus, Sandalwood, Amber',
        pairsAr: 'المسك الأبيض، الفانيليا، الحمضيات، الصندل، العنبر',
      );
    }
    if (lower.contains('sugar') || lower.contains('honey') || lower.contains('milk') || lower.contains('cream') || lower.contains('cacao') || lower.contains('chocolate') || lower.contains('pistachio') || lower.contains('hazelnut')) {
      return const NoteGuideInfo(
        emoji: '🍯',
        familyEn: 'Gourmand Family',
        familyAr: 'عائلة الغورماند (الحلو)',
        smellEn: 'Cozy, edible-sweet delight that adds warmth, richness, and irresistible comfort.',
        smellAr: 'نوتة غورماند دافية ولذيذة بتدّي العطر جاذبية ودفء مميز جداً.',
        pairsEn: 'Vanilla, Coffee, Spices, Amber, Musk',
        pairsAr: 'الفانيليا، القهوة، التوابل، العنبر، المسك',
      );
    }

    final arName = ScentTranslator.note(rawNote, true);
    return NoteGuideInfo(
      emoji: '✨',
      familyEn: 'Artisanal Fragrance Note',
      familyAr: 'مكوّن عطري مميز',
      smellEn: 'A distinctive perfumery ingredient ($rawNote) adding character and dimension to the fragrance pyramid.',
      smellAr: 'مكوّن عطري مميز ($arName) بيضيف بصمة وتفاصيل فريدة داخل هرم العطر.',
      pairsEn: 'Musk, Vanilla, Bergamot, Cedarwood',
      pairsAr: 'المسك، الفانيليا، البرغموت، خشب الأرز',
    );
  }
}
