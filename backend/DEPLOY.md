# نشر CRM على nreldn.atwebpages.com

الحزمة دي فيها حاجتين: الباك اند (PHP + MySQL) والفرونت (Flutter web مبني بـ base path = `/crm/`).

## 1. الملفات وفين تروح

الرفع على FTP لحساب AwardSpace، وجوه الفولدر `/nreldn.atwebpages.com/` (الـ web root):

```
crm/                     <-- الفولدر الموجود أصلاً، نستبدل اللي جواه
  index.html             <-- من build/web
  main.dart.js, flutter*.js, assets/, canvaskit/, icons/, manifest.json, favicon.png
  .htaccess              <-- من crm/.htaccess
  api/
    index.php
    config.php           <-- نسخة من config.example.php بعد تعديل القيم (مش موجودة في الحزمة)
    .htaccess
    lib/  db.php http.php auth.php repo.php
    db/   schema.sql seed.sql
```

مهم: **مش** نلمس فولدر `/M/` ولا أي حاجة بره `/crm/`.

## 2. قاعدة البيانات

من لوحة AwardSpace: MySQL Databases. خُد host و database name و user.
الباسورد من الـ vault: `AwardSpace MySQL naqaae`.

1. انسخ `api/config.example.php` إلى `api/config.php` على السيرفر.
2. املأ `db.host` و `db.name` و `db.user` و `db.password`.
3. غيّر `app.setup_key` لسلسلة عشوائية طويلة (32 حرف على الأقل).
4. غيّر `app.origin` لو الدومين مختلف (`http://nreldn.atwebpages.com`).

`config.php` محمي من الوصول المباشر بـ `.htaccess`، ومش بيتبعت في أي zip ولا مستودع.

## 3. التثبيت (مرة واحدة)

بعد رفع الملفات، نادِ health endpoint:

```
GET http://nreldn.atwebpages.com/crm/api/v1/health
```

لازم يرجع 200 و `{"ok":true,"db":"ok","seeded":false,...}`. لو رجع 503 يبقى الاتصال بقاعدة البيانات أو الجداول لسه مش موجودة.

بعد كده التثبيت بمفتاح `setup_key`:

```
POST http://nreldn.atwebpages.com/crm/api/v1/setup
Header: X-Setup-Key: <نفس القيمة اللي في config.php>
Body: {"admin_email":"...","admin_password":"...","admin_name":"..."}
```

بيرفع `schema.sql` و `seed.sql` (5 مراحل، 12 عميل، 11 وحدة، 11 صفقة، 10 مهام، أنشطة، أرقام مبيعات) وبعدها بيعمل مستخدم أدمن بـ `password_hash`.

للتأكد: نفس الـ health endpoint بيرجع `seeded: true` و `has_admin: true` وعدد الصفوف.

بديل لو phpMyAdmin أسهل: استورد `api/db/schema.sql` بعدين `api/db/seed.sql` بنفس الترتيب، وبعدين نادي `/v1/setup` بمستخدم الأدمن (الـ setup بيعيد إنشاء الجداول بأمان لأنها `CREATE TABLE IF NOT EXISTS` والـ seed بـ `ON DUPLICATE KEY UPDATE`).

**بعد التثبيت غيّر `setup_key` لقيمة جديدة** (أو سيبه، الـ endpoint محمي بالمفتاح وبيتحقق من الباسورد 10 حروف على الأقل).

## 4. الحساب الأول

الإيميل والباسورد اللي اتبعتوا في `/v1/setup` هما حساب الدخول للـ CRM. من الشاشة الأولى في التطبيق.

## 5. التحقق

```
GET  /crm/api/v1/health            -> 200 ok:true db:ok seeded:true
POST /crm/api/v1/auth/login        -> 200 access_token + user
GET  /crm/api/v1/crm/snapshot      -> 200 kpis/revenue/stages/deals/contacts/tasks/activities
PATCH /crm/api/v1/crm/deals/d4/stage  {"stage_id":"n"}   -> 200
PATCH /crm/api/v1/crm/tasks/t1        {"done":true}      -> 200
POST  /crm/api/v1/crm/contacts/c1/notes {"note":"..."}   -> 201
```

كل المسارات ما عدا `health` و`setup` و`login` و`refresh` محتاجة `Authorization: Bearer <access_token>`، وبترجع 401 من غيرها.

## 6. ملاحظات أمان

- PDO مع prepared statements، و`ATTR_EMULATE_PREPARES = false`، ومفيش أي استعلام مبني من مدخلات.
- `password_hash` / `password_verify` (bcrypt الافتراضي في PHP، وبيترقّى تلقائيًا لو الخوارزمية اتغيرت).
- توكن وصول 15 دقيقة + refresh توكن 14 يوم، الاتنين مخزّنين **مشفّرين بـ SHA-256** في قاعدة البيانات، والـ refresh في كوكي `HttpOnly; SameSite=Strict` على الويب.
- Rate limit على تسجيل الدخول: 6 محاولات فاشلة لكل إيميل/IP في 15 دقيقة.
- CORS مقفول على `app.origin` بس، ومفيش `*`.
- `.htaccess` بيمنع عرض المجلدات والوصول لـ `config.php` و`lib/` و`db/` والملفات `.sql`.
- `audit_log` بيسجل كل كتابة (تسجيل دخول، نقل صفقة، إغلاق مهمة، ملاحظة).

## 7. حدود نسخة PHP المجانية

الكود متوافق مع PHP 7.4+ وMySQL 5.7/MariaDB 10.x: مفيش JSON columns، مفيش window functions، مفيش CTE، ومفيش أي مكتبة خارجية (Composer غير مستخدم).

## 8. قاعدة البيانات مشتركة: كل الجداول ببادئة `crm_`

الحساب عنده قاعدة MySQL واحدة مستخدمة في مشروع تاني (194 جدول، وفيهم جدول `users`
بتاعهم). عشان كده **كل** جداول الـ CRM بقت ببادئة: `crm_users`, `crm_contacts`,
`crm_units`, `crm_deals`, `crm_stages`, `crm_tasks`, `crm_activities`, `crm_notes`,
`crm_contact_tags`, `crm_deal_stage_history`, `crm_revenue_points`, `crm_settings`,
`crm_audit_log`, `crm_auth_tokens`, `crm_auth_attempts`.

- مفيش `CREATE TABLE IF NOT EXISTS users` تاني: أي جدول من غير بادئة كان بيلمس
  جدول المشروع التاني.
- أسماء قيود الـ foreign keys كلها ببادئة `fk_crm_` كمان، لأن أسماء القيود فريدة
  على مستوى قاعدة البيانات كلها مش على مستوى الجدول.
- إعادة تثبيت: نادِ `/v1/setup` تاني بنفس الـ setup key. سكربتات الـ schema
  والـ seed كلها `IF NOT EXISTS` و `ON DUPLICATE KEY UPDATE`، فالتشغيل التاني
  آمن ومش بيمسح أي بيانات.

### تنظيف المحاولة الأولى (مرة واحدة، بعد المراجعة)

المحاولة الأولى عملت جداول من غير بادئة، وجدول `users` بتاعهم اتلمس. الفحص في
`api/db/legacy_check.sql`: شغّله الأول، راجع النتيجة، وبعدها امسح بس الجداول
اللي اتأكدت إنها بتاعتنا. متعملش `DROP` لأي جدول مش متأكد منه.

## 9. نسختين من الفرونت

| النسخة | البناء | بتشتغل فين |
| --- | --- | --- |
| نسخة الجهاز (device) | `flutter build web --release --base-href /crm/` | GitHub Pages أو أي هوست ستاتيك، البيانات في localStorage |
| نسخة الـ API (remote) | `--dart-define=CRM_REMOTE=true --dart-define=CRM_API_BASE=http://nreldn.atwebpages.com/crm/api/` | تترفع على نفس الـ origin بتاع الـ API، البيانات في MySQL |

نسخة الـ API بتفتح على شاشة دخول الإيميل والباسورد بتاعة السيرفر، ومفيش شاشة PIN
فيها. لو رفعتها على دومين تاني لازم تعدّل `app.origin` في `config.php` وتسيب
`CRM_API_BASE` على نفس القيمة، وإلا المتصفح هيرفض الطلب (CORS).

### نقاط الـ API اللي الفرونت بينادي عليها (v3)

```
GET   /v1/health
POST  /v1/setup                      (X-Setup-Key)
POST  /v1/auth/login | /v1/auth/refresh | /v1/auth/logout
GET   /v1/auth/me
GET   /v1/crm/snapshot
GET   /v1/crm/contacts | /v1/crm/deals | /v1/crm/tasks | /v1/crm/activities
POST  /v1/crm/contacts               (عميل جديد)
PATCH /v1/crm/contacts/{id}          (نقل مرحلة، تعديل، أو حذف: deleted=true)
POST  /v1/crm/deals                  (وحدة/كارت جديد على البورد)
PATCH /v1/crm/deals/{id}             (تعديل أو حذف)
PATCH /v1/crm/deals/{id}/stage       (نقل مرحلة)
PATCH /v1/crm/tasks/{id}             (تم/مش تم، أو حذف: deleted=true)
POST  /v1/crm/contacts/{id}/notes
GET   /v1/crm/contacts/{id}/timeline   (سجل الليد)
GET   /v1/crm/users                    (الفريق + عدد ليدات كل واحد)
POST  /v1/crm/users                    (مستخدم جديد — أدمن بس)
PATCH /v1/crm/users/{id}               (تعديل / إيقاف / تصفير الرقم السري)
POST  /v1/crm/tasks                    (مهمة جديدة + إشعار للمسؤول عنها)
GET   /v1/crm/notifications            (إشعارات المستخدم الحالي)
PATCH /v1/crm/notifications/{id}       (تحديد كمقروء)
```

`/v1/crm/snapshot` بقى فيه كمان `users` و `timeline` (سجل كل ليد) في نفس الرد،
فكارت الليد مش محتاج رحلة زيادة.

## 10. الترقية من v2 لـ v3

- كل حاجة إضافية: مفيش عمود اتشال ولا اتغيّر اسمه، والمسارات القديمة زي ما هي،
  فالنسخة القديمة من التطبيق بتفضل شغالة على v3.
- `lib/schema.php` بيشتغل مرة واحدة (بيعتمد على `crm_settings.schema_version`)
  وبيضيف الأعمدة الناقصة على الجداول الموجودة، لأن `CREATE TABLE IF NOT EXISTS`
  مش بتعدّل جدول موجود. على تثبيت جديد الـ `schema.sql` فيه كل حاجة من الأول.
- `crm_activities.kind` كان ENUM وبقى VARCHAR(32) عشان يستوعب أنواع زي
  `contact.stage`. القيم القديمة بتفضل زي ما هي.
- بعد رفع الملفات: نادِ `/v1/setup` تاني (آمن)، أو افتح `/v1/health` — الترقية
  بتحصل لوحدها على أول طلب. اتأكد إن `schema_version` بقى 3.
- المستخدم اللي بيتضاف من شاشة المستخدمين: الرقم السري بتاعه هو نفسه الباسورد
  الأول بتاعه (بنخزّن الاتنين hash)، فيقدر يدخل على طول بالإيميل + الرقم السري.
- اختبار المنطق من غير قاعدة بيانات: `php scripts/api-handler-test.php` (في
  أرشيف الكود) — بيشغّل الـ handlers كلها على قاعدة وهمية.

## 11. الصلاحيات على السيرفر (v3.1)

العزل مش في الشاشات بس، الـ API نفسه بيرشّح:

| الدور | بيشوف إيه |
| --- | --- |
| `admin` أو `manager` | كل الليدات، كل المستخدمين، كل المهام، كل السجل |
| `agent` (سيلز) | ليداته هو بس، بروفايله هو بس في قائمة المستخدمين، مهامه هو، إشعاراته، وسجل ليداته |

- `GET /v1/crm/snapshot` و `/contacts` و `/tasks` و `/activities` و `/users` و
  `/contacts/{id}/timeline` كلهم بيقروا الدور من التوكن ويرشّحوا على السيرفر.
- `agent` ميقدرش يعدّل ليد مش بتاعه (403)، وميقدرش يسند ليد لحد (403)، والليد
  اللي بيعمله بيتسجل عليه تلقائيًا.
- `agent` ميقدرش يعمل مهمة لحد تاني (403).
- البورد (`deals` و `units`) لسه مشروع الشركة كلها ومتاح لكل المستخدمين.
- الدور `manager` بيتسند عادي: `POST /v1/crm/users` أو `PATCH /v1/crm/users/{id}`
  بحقل `role` = `admin` أو `manager` أو `agent` (أو من شاشة المستخدمين: اكتب
  `manager` في خانة الدور). أي قيمة تانية بترجع 422 `invalid_role` بدل ما تتحول
  بصمت لـ agent.
- مينفعش تنزّل آخر أدمن نشط لدور أقل (422 `last_admin`)، ومينفعش توقف حسابك.
- الـ ENUM في `crm_users.role` بقى `admin/manager/agent`؛ الترقية بتحصل لوحدها
  (`schema_version` بقى 4).

## 12. هيدر التوثيق (مهم بعد كل رفع)

الاستضافات المشتركة زي AwardSpace بتشغّل PHP كـ CGI/FastCGI، وساعتها السيرفر
بيرمي هيدر `Authorization` قبل ما PHP تشوفه، وكل نداء محمي بيرجع 401.

الحل بقى جوه الحزمة نفسها، مش خطوة يدوية:

- `api/.htaccess` فيه `SetEnvIf Authorization` و`RewriteRule` بترجّع الهيدر
  لـ PHP (`HTTP_AUTHORIZATION`). رفع الملفات كفاية.
- `lib/auth.php` بيقرأ التوكن من `HTTP_AUTHORIZATION` أو
  `REDIRECT_HTTP_AUTHORIZATION` أو `apache_request_headers()`.
- التطبيق بيبعت نفس التوكن في هيدرين: `Authorization: Bearer ...` و
  `X-Auth-Token: ...`، والـ CORS بيسمح بالاتنين. لو استضافة رمت الأول، التاني
  بيشتغل من غير أي تدخل.

لو الـ 401 رجع تاني بعد رفع: جرّب `curl -H 'X-Auth-Token: <token>'
https://.../crm/api/v1/auth/me`. لو ردّ، المشكلة في الهيدر الأول وبس.
