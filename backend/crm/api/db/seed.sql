-- ============================================================
-- Nexus CRM — demo seed for a real-estate agency.
-- Arabic content matches what the app shipped with. Dates are
-- relative to import time so the board always looks current.
-- No user rows here: the first admin is created by /v1/setup.
-- ============================================================
SET NAMES utf8mb4;

INSERT INTO crm_stages (id, name, hint, sort_order, is_won) VALUES
  ('q', 'استفسار', 'عميل سأل عن وحدة أو مشروع', 1, 0),
  ('p', 'معاينة', 'اتفقنا على زيارة للوحدة', 2, 0),
  ('n', 'تفاوض', 'السعر وطريقة السداد على الطاولة', 3, 0),
  ('c', 'حجز', 'مقدم الحجز مستلم والعقد بيتجهز', 4, 0),
  ('w', 'تم البيع', 'اتقفل خلال آخر 30 يوم', 5, 1)
ON DUPLICATE KEY UPDATE name = VALUES(name), hint = VALUES(hint), sort_order = VALUES(sort_order), is_won = VALUES(is_won);

INSERT INTO crm_contacts (id, name, kind, role, company, phone, email, city, stage_id, score, value, last_touch) VALUES
  ('c1',  'أحمد فتحي',      'buyer',    'مشتري — سكن أول',        'كمبوند بالم جاردنز',        '+20 100 234 7781', 'a.fathy@gmail.com',             'القاهرة الجديدة', 'p', 82, 3350000,  NOW() - INTERVAL 3 HOUR),
  ('c2',  'منى عبد الرحمن', 'tenant',   'مستأجرة',                'المعادي — شارع 9',          '+20 122 887 1140', 'mona.abdelrahman@gmail.com',    'المعادي',         'p', 74, 18000,    NOW() - INTERVAL 9 HOUR),
  ('c3',  'كريم الشاذلي',   'investor', 'مستثمر',                 'أبراج النيل بلازا',         '+20 109 553 7712', 'karim.shazly@gmail.com',        'وسط البلد',       'q', 61, 6800000,  NOW() - INTERVAL 2 DAY),
  ('c4',  'هالة سمير',      'buyer',    'مشترية — استلام فوري',   'التجمع الخامس',             '+20 101 774 2210', 'hala.samir@gmail.com',          'التجمع الخامس',   'c', 91, 5100000,  NOW() - INTERVAL 1 DAY),
  ('c5',  'يوسف مصطفى',     'buyer',    'مشتري — ترقية سكن',      'ماونتن جاردنز',             '+20 106 118 3345', 'youssef.mostafa@gmail.com',     'الشيخ زايد',      'n', 88, 9800000,  NOW() - INTERVAL 5 HOUR),
  ('c6',  'سارة الجندي',    'buyer',    'مشترية — فيلا',          'كمبوند النخيل',             '+20 100 998 6677', 'sara.elgendy@gmail.com',        'السادس من أكتوبر', 'w', 96, 14200000, NOW() - INTERVAL 12 DAY),
  ('c7',  'عمر خالد',       'buyer',    'مشتري — سكن أول',        'جرين هيلز',                 '+20 111 234 9908', 'omar.khaled@gmail.com',         'مدينة نصر',       'q', 68, 4200000,  NOW() - INTERVAL 3 DAY),
  ('c8',  'دينا رمضان',     'seller',   'بائعة',                  'شقة — مدينة نصر',           '+20 128 664 1120', 'dina.ramadan@gmail.com',        'مدينة نصر',       'q', 57, 3900000,  NOW() - INTERVAL 6 DAY),
  ('c9',  'طارق العشري',    'tenant',   'مستأجر — مكتب',          'مدينة نصر — عباس العقاد',   '+20 122 445 8890', 'tarek.elashry@gmail.com',       'مدينة نصر',       'w', 79, 24000,    NOW() - INTERVAL 21 DAY),
  ('c10', 'نورهان عادل',    'buyer',    'مشترية — فيلا',          'كمبوند النخيل',             '+20 106 220 8890', 'nourhan.adel@gmail.com',        'الشيخ زايد',      'q', 52, 11500000, NOW() - INTERVAL 8 DAY),
  ('c11', 'محمود عبد اللطيف','buyer',   'مشتري — دوبلكس',         'سكاي للتطوير',              '+20 111 908 4467', 'mahmoud.abdelatif@gmail.com',   'القاهرة الجديدة', 'n', 71, 7200000,  NOW() - INTERVAL 9 DAY),
  ('c12', 'ليلى حسني',      'buyer',    'مشترية — سكن عائلي',     'زايد هايتس',                '+20 128 335 9012', 'laila.hosny@gmail.com',         'الشيخ زايد',      'c', 84, 6400000,  NOW() - INTERVAL 10 DAY)
ON DUPLICATE KEY UPDATE name = VALUES(name), role = VALUES(role), stage_id = VALUES(stage_id), score = VALUES(score), value = VALUES(value);

INSERT INTO crm_contact_tags (contact_id, tag) VALUES
  ('c1','شقة 2 غرف'),('c1','تمويل عقاري'),('c2','إيجار مفروش'),('c3','مكاتب إدارية'),('c3','عائد إيجاري'),
  ('c4','مقدم حجز'),('c4','استلام فوري'),('c5','بنتهاوس'),('c5','خصم'),('c6','فيلا مستقلة'),('c6','سداد نقدي'),
  ('c7','3 غرف'),('c7','فيو جنينة'),('c8','عرض وحدة'),('c8','عمولة 2%'),('c9','مكتب صغير'),('c10','توين هاوس'),
  ('c10','استلام فوري'),('c11','سداد 8 سنين'),('c12','4 غرف'),('c12','تمويل بنكي')
ON DUPLICATE KEY UPDATE tag = VALUES(tag);

INSERT INTO crm_units (id, code, title, unit_type, compound, city, area_sqm, bedrooms, bathrooms, price, purpose, status, seller_id) VALUES
  ('u1',  'GH-A3-12',  'شقة 3 غرف — كمبوند جرين هيلز',        'apartment', 'جرين هيلز',        'القاهرة الجديدة', 145, 3, 2, 4200000,  'sale', 'available', NULL),
  ('u2',  'NKH-TH-07', 'فيلا توين هاوس — كمبوند النخيل',       'townhouse', 'النخيل للتطوير',   'الشيخ زايد',      240, 4, 3, 11500000, 'sale', 'available', NULL),
  ('u3',  'NPB-OF-05', 'مكتب إداري 120م — أبراج النيل بلازا',  'office',    'النيل بلازا',      'وسط البلد',       120, 0, 2, 6800000,  'sale', 'available', NULL),
  ('u4',  'PG-A2-08',  'شقة 2 غرف — كمبوند بالم جاردنز',       'apartment', 'بالم جاردنز',      'القاهرة الجديدة', 105, 2, 1, 3350000,  'sale', 'reserved',  NULL),
  ('u5',  'MA-A2-15',  'إيجار شقة 2 غرف — المعادي',            'apartment', 'المعادي — شارع 9', 'المعادي',         110, 2, 1, 18000,    'rent', 'available', NULL),
  ('u6',  'MG-PH-02',  'شقة بنتهاوس — كمبوند ماونتن فيو',      'penthouse', 'ماونتن جاردنز',    'الشيخ زايد',      210, 4, 3, 9800000,  'sale', 'reserved',  NULL),
  ('u7',  'SK-DX-11',  'دوبلكس 4 غرف — كمبوند سكاي',           'duplex',    'سكاي للتطوير',     'القاهرة الجديدة', 260, 4, 3, 7200000,  'sale', 'available', NULL),
  ('u8',  'T5-A3-21',  'شقة 3 غرف — التجمع الخامس',            'apartment', 'الحي الخامس',      'التجمع الخامس',   150, 3, 2, 5100000,  'sale', 'reserved',  NULL),
  ('u9',  'ZH-A4-09',  'شقة 4 غرف — الشيخ زايد',               'apartment', 'زايد هايتس',       'الشيخ زايد',      185, 4, 3, 6400000,  'sale', 'reserved',  NULL),
  ('u10', 'NKH-VL-03', 'فيلا مستقلة — كمبوند النخيل',          'villa',     'النخيل للتطوير',   'السادس من أكتوبر', 380, 5, 4, 14200000, 'sale', 'sold',      'c6'),
  ('u11', 'NS-OF-04',  'إيجار مكتب 80م — مدينة نصر',           'office',    'مدينة نصر — عباس العقاد', 'مدينة نصر', 80, 0, 1, 24000,    'rent', 'rented',    NULL)
ON DUPLICATE KEY UPDATE title = VALUES(title), price = VALUES(price), status = VALUES(status);

INSERT INTO crm_deals (id, title, unit_id, contact_id, stage_id, owner_name, value, probability, expected_close, note, stage_entered_at) VALUES
  ('d1',  'شقة 3 غرف — كمبوند جرين هيلز',       'u1',  'c7',  'q', 'نور',   4200000,  30, CURDATE() + INTERVAL 34 DAY, 'بيدور على 3 غرف بفيو جنينة، الدور التالت أو الرابع', NOW() - INTERVAL 6 DAY),
  ('d2',  'فيلا توين هاوس — كمبوند النخيل',     'u2',  'c10', 'q', 'سلمى',  11500000, 25, CURDATE() + INTERVAL 45 DAY, 'عايزة فيلا استلام فوري', NOW() - INTERVAL 3 DAY),
  ('d3',  'مكتب إداري 120م — أبراج النيل بلازا','u3',  'c3',  'q', 'نور',   6800000,  20, CURDATE() + INTERVAL 60 DAY, 'شركة عايزة مقر إداري قريب من وسط البلد', NOW() - INTERVAL 11 DAY),
  ('d4',  'شقة 2 غرف — كمبوند بالم جاردنز',     'u4',  'c1',  'p', 'نور',   3350000,  55, CURDATE() + INTERVAL 21 DAY, 'معاينة يوم السبت الساعة 12', NOW() - INTERVAL 8 DAY),
  ('d5',  'إيجار شقة 2 غرف — المعادي',          'u5',  'c2',  'p', 'سلمى',  18000,    50, CURDATE() + INTERVAL 28 DAY, 'إيجار شهري، عايزة مفروش', NOW() - INTERVAL 5 DAY),
  ('d6',  'شقة بنتهاوس — كمبوند ماونتن فيو',    'u6',  'c5',  'n', 'نور',   9800000,  70, CURDATE() + INTERVAL 12 DAY, 'السعر هو النقطة الأخيرة، عايز خصم 5%', NOW() - INTERVAL 14 DAY),
  ('d7',  'دوبلكس 4 غرف — كمبوند سكاي',         'u7',  'c11', 'n', 'كريم',  7200000,  65, CURDATE() + INTERVAL 18 DAY, 'عايز السداد على 8 سنين بدل 6', NOW() - INTERVAL 4 DAY),
  ('d8',  'شقة 3 غرف — التجمع الخامس',          'u8',  'c4',  'c', 'سلمى',  5100000,  85, CURDATE() + INTERVAL 6 DAY,  'مقدم الحجز اتدفع، العقد عند المحامي', NOW() - INTERVAL 2 DAY),
  ('d9',  'شقة 4 غرف — الشيخ زايد',             'u9',  'c12', 'c', 'نور',   6400000,  80, CURDATE() + INTERVAL 9 DAY,  'مستنيين موافقة البنك على التمويل', NOW() - INTERVAL 9 DAY),
  ('d10', 'فيلا مستقلة — كمبوند النخيل',        'u10', 'c6',  'w', 'نور',   14200000, 100, CURDATE() - INTERVAL 12 DAY, 'اتقفل — التسليم يونيو 2027', NOW() - INTERVAL 12 DAY),
  ('d11', 'إيجار مكتب 80م — مدينة نصر',         'u11', 'c9',  'w', 'كريم',  24000,    100, CURDATE() - INTERVAL 21 DAY, 'اتقفل — عقد سنتين', NOW() - INTERVAL 21 DAY)
ON DUPLICATE KEY UPDATE title = VALUES(title), stage_id = VALUES(stage_id), value = VALUES(value), probability = VALUES(probability), note = VALUES(note);

UPDATE crm_deals SET closed_at = stage_entered_at WHERE stage_id = 'w' AND closed_at IS NULL;

INSERT INTO crm_tasks (id, title, project, contact_id, due_at, done, priority, owner_name) VALUES
  ('t1', 'متابعة أحمد فتحي قبل معاينة السبت',        'كمبوند بالم جاردنز', 'c1',  CURDATE() + INTERVAL 11 HOUR,      0, 'high',     'نور'),
  ('t2', 'إرسال عقد الحجز لهالة سمير',               'التجمع الخامس',      'c4',  CURDATE() + INTERVAL 14 HOUR,      0, 'critical', 'نور'),
  ('t3', 'اجتماع مراجعة الوحدات الأسبوعي',           'داخلي',              NULL,  CURDATE() + INTERVAL 17 HOUR,      0, 'normal',   'الفريق'),
  ('t4', 'تجهيز ملف وحدة لنورهان عادل',              'كمبوند النخيل',      'c10', NOW() + INTERVAL 1 DAY + INTERVAL 3 HOUR, 0, 'high', 'سلمى'),
  ('t5', 'مراجعة أوراق التمويل العقاري لليلى حسني',  'زايد هايتس',         'c12', NOW() + INTERVAL 2 DAY,           0, 'normal',   'نور'),
  ('t6', 'الاتصال بمنى عبد الرحمن بخصوص الإيجار المفروش', 'المعادي — شارع 9', 'c2', NOW() + INTERVAL 3 DAY,          0, 'low',      'سلمى'),
  ('t7', 'إرسال ملخص المعاينة للعميل',               'ماونتن جاردنز',      'c5',  NOW() - INTERVAL 5 HOUR,           0, 'high',     'نور'),
  ('t8', 'تحديث صور الوحدات على الموقع',             'داخلي',              NULL,  NOW() - INTERVAL 1 DAY,            1, 'low',      'كريم'),
  ('t9', 'تجديد إعلان الوحدات على البوابات',         'داخلي',              NULL,  NOW() - INTERVAL 2 DAY,            1, 'normal',   'سلمى'),
  ('t10','مراجعة عمولة بيع فيلا النخيل',             'كمبوند النخيل',      'c6',  NOW() + INTERVAL 4 DAY,            0, 'normal',   'كريم')
ON DUPLICATE KEY UPDATE title = VALUES(title), due_at = VALUES(due_at), done = VALUES(done), priority = VALUES(priority);

INSERT INTO crm_activities (id, kind, title, detail, contact_id, deal_id, who, at_time) VALUES
  ('a1', 'call',    'اتصال بأحمد فتحي',        'أكد معاينة السبت 12 الضهر',      'c1',  'd4',  'نور',  NOW() - INTERVAL 3 HOUR),
  ('a2', 'whatsapp','ملف وحدة اتبعت لنورهان',  'توين هاوس النخيل + الخريطة',     'c10', 'd2',  'سلمى', NOW() - INTERVAL 8 HOUR),
  ('a3', 'meeting', 'اجتماع مع يوسف مصطفى',    'طلب خصم 5% على البنتهاوس',       'c5',  'd6',  'نور',  NOW() - INTERVAL 1 DAY),
  ('a4', 'deal',    'مقدم حجز هالة سمير',      'المقدم اتحصّل والعقد بيتجهز',    'c4',  'd8',  'سلمى', NOW() - INTERVAL 2 DAY),
  ('a5', 'email',   'أوراق التمويل لليلى حسني','اتبعتت للبنك للمراجعة',          'c12', 'd9',  'نور',  NOW() - INTERVAL 3 DAY),
  ('a6', 'note',    'عرض جديد من دينا رمضان',  'شقة مدينة نصر بترخيص بيع',       'c8',  NULL,  'كريم', NOW() - INTERVAL 4 DAY)
ON DUPLICATE KEY UPDATE title = VALUES(title), detail = VALUES(detail);

INSERT INTO crm_revenue_points (label, actual, target, sort_order) VALUES
  ('يناير', 3200000, 4000000, 1), ('فبراير', 4100000, 4200000, 2), ('مارس', 3800000, 4500000, 3),
  ('أبريل', 5200000, 4800000, 4), ('مايو', 6100000, 5200000, 5), ('يونيو', 5600000, 5500000, 6),
  ('يوليو', 7300000, 6000000, 7), ('أغسطس', 6900000, 6400000, 8), ('سبتمبر', 8100000, 6800000, 9),
  ('أكتوبر', 7600000, 7200000, 10), ('نوفمبر', 9200000, 7800000, 11), ('ديسمبر', 9800000, 8500000, 12);

INSERT INTO crm_settings (k, v) VALUES ('target_value', '24000000'), ('currency', 'EGP'), ('company_name', 'نيكسوس للعقارات')
ON DUPLICATE KEY UPDATE v = VALUES(v);
