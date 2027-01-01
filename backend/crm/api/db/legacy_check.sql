-- ============================================================
-- فحص بقايا أول محاولة تثبيت (قبل ما الجداول تاخد البادئة crm_).
-- شغّل الاستعلامات دي في phpMyAdmin الأول، وشوف النتيجة قبل أي DROP.
-- قاعدة البيانات دي مشتركة مع مشروع تاني (194 جدول)، فممنوع تمسح
-- أي جدول بالاسم من غير ما تتأكد إنه بتاعنا.
-- ============================================================

-- 1) الجداول القديمة اللي ممكن تكون اتعملت من غير بادئة، وحجمها.
SELECT table_name AS old_table, table_rows AS approx_rows
FROM information_schema.tables
WHERE table_schema = DATABASE()
  AND table_name IN ('users','auth_tokens','auth_attempts','stages','contacts',
                     'contact_tags','units','deals','deal_stage_history','tasks',
                     'activities','notes','revenue_points','settings','audit_log')
ORDER BY table_name;

-- 2) أعمدة جدول users الموجود: لو فيه password_hash و role يبقى ده بتاعنا،
--    ولو مفيهوش يبقى ده جدول المشروع التاني وبنستخدمه بالغلط (ساعتها منعملش
--    أي حاجة عليه غير إننا نتأكد إن مفيش صف اتضاف من عندنا).
SELECT column_name AS col, data_type AS type
FROM information_schema.columns
WHERE table_schema = DATABASE() AND table_name = 'users'
ORDER BY ordinal_position;

-- 3) لو الجدول بتاعهم: شوف هل اتضاف صف بإيميل بتاعنا (استبدل الإيميل).
--    لو ظهر صف واحد بس هو اللي احنا ضفناه، امسحه بالـ id بتاعه.
SELECT id, email FROM users WHERE email LIKE '%nreldn%' OR email LIKE '%nexus%';

-- 4) بعد ما تتأكد، المسح الآمن للجداول اللي احنا عملناها في المحاولة الأولى
--    (شيل التعليق سطر سطر بعد المراجعة):
-- DROP TABLE IF EXISTS contact_tags, deal_stage_history, notes, activities,
--   revenue_points, audit_log, auth_attempts, auth_tokens, stages, contacts,
--   units, deals, tasks, settings;
-- ملاحظة: settings و notes و tasks أسماء عامة، راجعهم في خطوة 1 الأول.
