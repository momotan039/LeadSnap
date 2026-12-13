# LeadSnap — تصحيحات التصميم (تحل محل ما يخالفها في الـ PRD)

## 1) الثغرات الأربع

| الثغرة | الحل |
|---|---|
| ردود العملاء | `GET/POST /api/v1/webhooks/whatsapp`: التحقق من `X-Hub-Signature-256`، تحديد الشركة من `metadata.phone_number_id`، مطابقة العميل بالهاتف أو BSUID، ثم `lead_replied=true` |
| توجيه Multi-tenant | `/api/v1/ingest/elementor/[source_id]?token=...` ونقارن SHA-256 للتوكن مع `source_secrets.webhook_secret_hash` |
| القوالب | `welcome_template_name`, `followup_template_name`, `template_language` في `tenants` |
| العزل | RLS على كل الجداول، وGRANT محدود، والتوكنات في جداول لا يصل إليها المتصفح إطلاقًا ومشفرة بـ AES-256-GCM |

ملاحظة: RLS وحده لا يخفي التوكن عن صاحب الحساب في المتصفح، ولا يقيّد كود السيرفر الذي يستخدم المفتاح السري. لذلك فصلنا الأسرار، ونفلتر بـ `tenant_id` في الكود.

## 2) ثغرات إضافية يجب إصلاحها
- **Elementor لا يرسل JSON:** الـ Webhook يرسل `form-encoded`. استخدم `request.formData()`، ولا تعتمد على Headers مخصصة.
- **Meta Lead Ads لا يرسل بيانات العميل:** يرسل `leadgen_id` و`page_id` فقط، ثم تجلب البيانات من Graph API بتوكن الصفحة (صلاحية `leads_retrieval`، وتحتاج App Review لصفحات العملاء).
- **BSUID وأسماء المستخدمين:** قد يصل رد بدون رقم هاتف إذا لم يكن هناك تواصل خلال آخر 30 يومًا. لذلك نحفظ `wa_bsuid`.
- **تكرار الأحداث:** Meta تعيد إرسال الـ Webhooks. `wamid` فريد، والهاتف فريد لكل شركة (إعادة تعبئة النموذج لا ترسل ترحيبًا ثانيًا).
- **الموافقة والإلغاء:** رسائل المتابعة التسويقية في إسرائيل تخضع لقانون السبام (سعيف 30א). أضف مربع موافقة في النموذج، واحفظ `consent_at`، ولا ترسل متابعة بدونه، واحترم كلمات الإلغاء.
- **التكلفة:** رسائل القوالب مدفوعة حسب الفئة والدولة. راجع جدول أسعار Meta قبل تسعير الخدمة.

## 3) قرارات ثابتة
- تطبيق Meta واحد للمنصة (App Secret واحد وWebhook واحد). ربط أرقام العملاء يدوي في الـ MVP، وEmbedded Signup لاحقًا.
- Upstash Workflow (وليس Inngest) حتى لا يتشتت الموديل.
- Node runtime وليس Edge.
- شركة واحدة لكل مستخدم.

## 4) مسار العميل
استقبال ← حفظ (`new`) ← ترحيب (`contacted`) ← جدولة 24 ساعة ← عند التنفيذ: أرسل المتابعة فقط إذا `status='contacted'` و`lead_replied=false` و`consent_at` موجود والاشتراك غير `suspended`.

## 5) متغيرات البيئة
`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY`, `META_APP_SECRET`, `META_VERIFY_TOKEN`, `META_GRAPH_VERSION`, `WHATSAPP_TEST_PHONE_NUMBER_ID`, `WHATSAPP_TEST_TOKEN`, `WHATSAPP_TEST_RECIPIENT`, `ENCRYPTION_KEY`, `APP_URL`, `QSTASH_TOKEN`, `QSTASH_URL`, `QSTASH_CURRENT_SIGNING_KEY`, `QSTASH_NEXT_SIGNING_KEY`, `FOLLOWUP_DELAY_SECONDS`, `DEV_TENANT_ID`, `ADMIN_USER_ID`
