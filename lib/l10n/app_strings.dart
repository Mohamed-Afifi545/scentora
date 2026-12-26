class AppStrings {
  final bool isArabic;

  const AppStrings(this.isArabic);

  String t(String en, String ar) => isArabic ? ar : en;

  // Navigation & App Shell
  String get appName => t('Scentora', 'سينتورا');
  String get appSubtitle => t('Perfume Wardrobe & Layering Studio', 'خزانة العطور واستوديو اللايرنج');
  String get navWardrobe => t('Wardrobe', 'عطوري');
  String get navCategories => t('Occasions', 'المناسبات');
  String get navLayering => t('Layering', 'لايرنج');
  String get navPickForMe => t('Pick Today', 'اختارلي');

  // Wardrobe
  String get searchHint => t('Search by perfume, brand, or note...', 'ابحثي باسم العطر، البراند، أو النوتة...');
  String get allFilter => t('All', 'الكل');
  String get favoritesFilter => t('Favorites', 'المفضلة');
  String get wishlistFilter => t('Wishlist', 'الأمنيات');
  String get addPerfume => t('Add Perfume', 'إضافة عطر');
  String get emptyWardrobeTitle => t('Your perfume wardrobe is empty', 'خزانة عطورك فاضية حالياً');
  String get emptyWardrobeSub => t(
      'Tap + Add Perfume to add your fragrances in real time with Fragrantica-style notes and accords.',
      'اضغطي على إضافة عطر عشان تضيفي برفيوماتك فوراً بالنوتس والأكوردز بتاعة فراغرانتيكا.');
  String get noSearchResults => t('No perfumes match your filter', 'مفيش عطور مطابقة للبحث ده');
  String get clearFilters => t('Clear Filters', 'مسح الفلاتر');
  String scentsCount(int n) => isArabic ? '$n عطر' : '$n ${n == 1 ? "scent" : "scents"}';

  // Perfume Detail
  String get mainAccords => t('Main Accords', 'الأكوردز الرئيسية');
  String get fragrancePyramid => t('Fragrance Pyramid', 'هرم النوتس');
  String get topNotes => t('Top Notes', 'النوتس العليا (الافتتاحية)');
  String get heartNotes => t('Heart Notes', 'نوتس القلب (الوسط)');
  String get baseNotes => t('Base Notes', 'نوتس القاعدة');
  String get seasonAndTime => t('Season & Time of Day', 'الموسم والوقت المناسب');
  String get spring => t('Spring', 'الربيع');
  String get summer => t('Summer', 'الصيف');
  String get fall => t('Fall', 'الخريف');
  String get winter => t('Winter', 'الشتاء');
  String get day => t('Day', 'نهار');
  String get night => t('Night', 'ليل');
  String get performance => t('Performance', 'الأداء والثبات');
  String get longevity => t('Longevity', 'الثبات');
  String get sillage => t('Sillage', 'الفوحان');
  String get openFragrantica => t('View on Fragrantica', 'عرض على فراغرانتيكا');
  String get layeringMatches => t('Layering Matches From Your Wardrobe', 'اقتراحات اللايرنج من مجموعتك');
  String get layeringMatchesSub => t(
      'Smart pairings calculated from your collection’s notes & accords',
      'كومبوهات ذكية محسوبة من النوتس والأكوردز بتاعة عطورك');
  String get needMoreForLayering => t(
      'Add at least 2 perfumes to unlock smart layering recommendations.',
      'ضيفي عطرين على الأقل عشان تظهرلك اقتراحات اللايرنج الذكية.');
  String get sprayOrder => t('Spray Order', 'ترتيب الرش');
  String get firstSpray => t('1st (Base)', 'الأول (القاعدة)');
  String get secondSpray => t('2nd (Top)', 'التاني (فوقه)');
  String get whyItWorks => t('Why it works', 'ليه لايقين على بعض');
  String get saveCombo => t('Save & Rate', 'حفظ وتقييم');
  String get comboSaved => t('Combo saved to your Layering Studio!', 'تم حفظ الكومبو في استوديو اللايرنج!');
  String get personalNotes => t('Personal Notes', 'ملاحظاتك الشخصية');
  String get changePhoto => t('Change Photo', 'تغيير الصورة');
  String get editPerfume => t('Edit Perfume', 'تعديل العطر');
  String get deletePerfume => t('Delete Perfume', 'حذف العطر');
  String get deleteConfirm => t(
      'Remove this perfume from your wardrobe?',
      'هل متأكدة إنك عايزة تحذفي العطر ده من مجموعتك؟');
  String get cancel => t('Cancel', 'إلغاء');
  String get delete => t('Delete', 'حذف');
  String get save => t('Save', 'حفظ');

  // Add / Edit Perfume
  String get newPerfumeTitle => t('Add New Perfume', 'إضافة عطر جديد');
  String get quickFillTitle => t('Quick-Fill from Fragrantica Catalog', 'تعبئة سريعة من كتالوج فراغرانتيكا');
  String get quickFillHint => t('Type a famous perfume (e.g. Libre, Baccarat, Aventus)...', 'اكتبي اسم عطر مشهور (زي Libre أو Baccarat)...');
  String get quickFillApplied => t('Prefilled notes & accords — feel free to customize!', 'تمت تعبئة النوتس والأكوردز — تقدري تعدلي أي حاجة!');
  String get basicInfo => t('Basic Information', 'البيانات الأساسية');
  String get perfumeName => t('Perfume Name *', 'اسم العطر *');
  String get brandName => t('Brand / House *', 'البراند / الدار *');
  String get concentration => t('Concentration', 'التركيز');
  String get fragranticaUrl => t('Fragrantica URL (optional)', 'لينك فراغرانتيكا (اختياري)');
  String get bottlePhoto => t('Bottle Photo (optional)', 'صورة الإزازة (اختياري)');
  String get fromGallery => t('Gallery', 'المعرض');
  String get fromCamera => t('Camera', 'الكاميرا');
  String get removePhoto => t('Use Bottle Art', 'استخدام رسم الإزازة');
  String get occasionsCategories => t('Occasion Categories', 'تصنيفات المناسبات');
  String get addCustomCategory => t('+ New Category', '+ كاتيجوري جديد');
  String get addNoteHint => t('Add a note and press +', 'اكتبي نوتة واضغطي +');
  String get addAccord => t('Add Accord', 'إضافة أكورد');
  String get requiredFields => t('Please enter both perfume name and brand.', 'من فضلك اكتبي اسم العطر والبراند.');

  // Categories
  String get categoriesTitle => t('Occasion Categories', 'كاتيجوريز المناسبات');
  String get categoriesSubtitle => t('Organize your scents by mood, dress code & season', 'رتبي عطورك حسب المناسبة، الشغل، السهرة، والموسم');
  String get createCategory => t('New Category', 'كاتيجوري جديد');
  String get editCategory => t('Edit Category', 'تعديل الكاتيجوري');
  String get categoryNameEn => t('Category Name (English)', 'اسم الكاتيجوري (إنجليزي)');
  String get categoryNameAr => t('Category Name (Arabic)', 'اسم الكاتيجوري (عربي)');
  String get categoryDesc => t('Short Description', 'وصف مختصر');

  // Layering Studio
  String get layeringStudio => t('Layering Studio', 'استوديو اللايرنج');
  String get discoverTab => t('Smart Discover', 'اقتراحات ذكية');
  String get savedTab => t('My Saved Combos', 'كومبوهاتي المحفوظة');
  String get logCustomCombo => t('Create Custom Combo', 'تسجيل كومبو جديد');
  String get noSavedCombos => t('No saved combos yet', 'لسه محفظتيش أي كومبو');
  String get noSavedCombosSub => t(
      'Save any suggested pairing or log your own favorite experiments with ratings.',
      'احفظي أي كومبو مقترح أو سجلي تجاربك الخاصة وتقييمك ليها.');
  String get matchScore => t('Match', 'توافق');
  String get yourRating => t('Your Rating', 'تقييمك');
  String get comboNoteHint => t('How did it smell? Longevity, compliments...', 'كان ريحته إيه؟ الثبات، الإطراءات...');

  // Pick For Me
  String get pickForMeTitle => t('Pick For Me Today', 'اختارلي عطر النهاردة');
  String get pickForMeSub => t('Tell me your plans and I will curate the perfect scent from your wardrobe', 'قوليلي رايحة فين والجو إيه وهختارلك أنسب عطر أو كومبو من مجموعتك');
  String get selectOccasion => t('1. What is the occasion?', '١. إيه المناسبة النهاردة؟');
  String get selectWeather => t('2. Weather / Season?', '٢. الجو أو الموسم إيه؟');
  String get selectStyle => t('3. Single scent or layering combo?', '٣. عطر واحد ولا كومبو لايرنج؟');
  String get singleScent => t('Single Scent', 'عطر واحد');
  String get layeringCombo => t('Layering Combo', 'كومبو لايرنج');
  String get revealPick => t('Curate My Scent', 'رشحلي النهاردة');
  String get shufflePick => t('Try Another Option', 'اقتراح تاني');
  String get weatherWarm => t('Warm', 'حر');
  String get weatherMild => t('Mild', 'معتدل');
  String get weatherCool => t('Cool', 'برد');

  // Settings
  String get settings => t('Settings', 'الإعدادات');
  String get language => t('Language', 'اللغة');
  String get appearance => t('Appearance', 'المظهر');
  String get lightMode => t('Light', 'فاتح');
  String get darkMode => t('Dark', 'داكن');
  String get sampleData => t('Starter Sample Collection', 'مجموعة العطور التجريبية');
  String get clearSamples => t('Clear Sample Perfumes', 'مسح العطور التجريبية');
  String get loadSamples => t('Restore Sample Perfumes', 'استعادة العطور التجريبية');
  String get samplesCleared => t('Sample perfumes cleared. Your own perfumes are safe!', 'تم مسح العطور التجريبية وعطورك الخاصة محفوظة!');
  String get samplesLoaded => t('Starter sample perfumes restored!', 'تمت استعادة العطور التجريبية!');
}
