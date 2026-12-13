# PLAN.md — 6 أسابيع، 36 مهمة

**طريقة العمل:** 6 أيام عمل، واليوم السابع احتياط. أرفق `RULES.md` مع **كل** مهمة (غير مكرر في الجداول)، ومعه المراجع المذكورة فقط. الأهداف بالإنجليزية لتلصقها للموديل كما هي. بعد كل مهمة: `npx tsc --noEmit` ثم اختبار ثم commit.

**قبل اليوم 1 (خارج المهام):** أنشئ Meta App ومنتج WhatsApp ورقم الاختبار، وأضف هاتفك كمستلم. قدّم قالبي الترحيب والمتابعة (بمتغير `{{1}}`) مبكرًا لأن الموافقة قد تتأخر. ثبّت `cloudflared` للحصول على رابط HTTPS محلي.

(👤 = مهمة تنفذها بنفسك دون الموديل)

## الأسبوع 1 — الأساس
| # | الملف المستهدف | الهدف | المراجع |
|---|---|---|---|
| 1 👤 | `package.json`, `tsconfig.json` | create-next-app (TS, Tailwind, src). Add supabase-js, @supabase/ssr, zod, server-only. | — |
| 2 👤 | `supabase/migrations/0001_init.sql` | Run schema.sql. Create a dev user in Supabase Auth, insert its tenant, save DEV_TENANT_ID. | `schema.sql` |
| 3 | `src/lib/env.ts`, `.env.example` | Zod-validated env, lazy per group so missing later-week vars don't crash. | `ARCHITECTURE.md` |
| 4 | `src/types/db.ts`, `src/types/whatsapp.ts` | Types matching the schema and Meta payloads (paste a real sample from Meta docs). | `schema.sql` |
| 5 | `src/services/whatsapp.service.ts`, `src/app/api/dev/send-test/route.ts` | sendTemplate() returning wamid. Dev route sends one real message; 404 in production. | `env.ts`, `whatsapp.ts` |
| 6 | `src/app/api/v1/webhooks/whatsapp/route.ts`, `src/lib/signature.ts` | GET verify handshake; POST checks signature on raw body and logs message type. Reply from your phone to test. | `env.ts`, `whatsapp.ts` |

## الأسبوع 2 — محرك الاستقبال
| # | الملف المستهدف | الهدف | المراجع |
|---|---|---|---|
| 7 | `src/lib/supabase/admin.ts`, `src/lib/crypto.ts` | Secret-key client; AES-256-GCM encrypt/decrypt and SHA-256 compare. | `env.ts`, `db.ts` |
| 8 | `src/services/lead.service.ts`, `src/lib/phone.ts` | Normalize Israeli 05X to 9725X. createLead() ignores duplicate phone and reports it. | `db.ts`, `admin.ts` |
| 9 | `src/services/welcome.service.ts` | Load tenant + decrypted token, send template, save message, set contacted. On error set failed. | `whatsapp.service.ts`, `lead.service.ts`, `crypto.ts` |
| 10 | `src/services/ingest/elementor.service.ts`, `src/app/api/v1/ingest/elementor/[source_id]/route.ts` | Verify token, parse formData (name, phone, consent), create lead, send welcome. | `lead.service.ts`, `welcome.service.ts`, `crypto.ts` |
| 11 | `src/services/ingest/meta.service.ts`, `src/app/api/v1/ingest/meta/route.ts` | Verify handshake + signature; resolve page_id, fetch lead by leadgen_id, reuse createLead and welcome. | `lead.service.ts`, `welcome.service.ts`, `signature.ts` |
| 12 | `src/services/inbound.service.ts`, `src/app/api/v1/webhooks/whatsapp/route.ts` | Resolve tenant by phone_number_id, match phone or BSUID, save reply once, set lead_replied. | `db.ts`, `whatsapp.ts`, `phone.ts` |

## الأسبوع 3 — لوحة التحكم
⚠️ لا يوجد تسجيل دخول بعد: **لا تنشر اللوحة قبل الأسبوع 5.**
| # | الملف المستهدف | الهدف | المراجع |
|---|---|---|---|
| 13 | `src/services/tenant-context.ts`, `src/app/dashboard/layout.tsx` | getTenantId() returns DEV_TENANT_ID. Simple RTL-safe shell with nav. | `env.ts` |
| 14 | `src/services/dashboard.service.ts` | listLeads(tenantId, page) newest first, 20 per page. | `db.ts`, `admin.ts` |
| 15 | `src/components/LeadsTable.tsx`, `src/components/StatusBadge.tsx` | Presentational table and status colors. No data fetching. | `db.ts` |
| 16 | `src/app/dashboard/page.tsx` | Server component: load leads, render table, empty state. | `dashboard.service.ts`, `tenant-context.ts`, `LeadsTable.tsx` |
| 17 | `src/services/settings.service.ts`, `src/app/dashboard/settings/actions.ts` | Server actions: save template names, language, phone number ID, encrypted token. Zod. | `db.ts`, `crypto.ts`, `tenant-context.ts` |
| 18 | `src/app/dashboard/settings/page.tsx` | Settings form. Never send the stored token to the client; show "configured" only. | `settings.service.ts`, `actions.ts` |

## الأسبوع 4 — المتابعة الذكية
| # | الملف المستهدف | الهدف | المراجع |
|---|---|---|---|
| 19 | `src/services/followup.service.ts` | Atomic conditional UPDATE claims the lead (rules in ARCHITECTURE §4), then send; release claim on failure. | `ARCHITECTURE.md`, `welcome.service.ts`, `db.ts` |
| 20 | `src/app/api/v1/workflows/followup/route.ts` | Add @upstash/workflow. serve(): sleep FOLLOWUP_DELAY_SECONDS, then run follow-up. | `followup.service.ts`, `env.ts`, official Upstash Next.js snippet |
| 21 | `src/services/followup-trigger.ts`, `src/services/welcome.service.ts` | Trigger workflow after successful welcome; store follow_up_scheduled_at. Test with 60s delay. | `followup/route.ts`, `env.ts` |
| 22 | `src/services/inbound.service.ts` | Opt-out words (STOP, הסר, إلغاء) set status opted_out; welcome and follow-up must skip it. | `db.ts`, `followup.service.ts` |
| 23 | `src/services/inbound.service.ts`, `src/app/api/v1/webhooks/whatsapp/route.ts` | Handle delivery statuses by wamid (sent/delivered/read/failed + error code). Never downgrade. | `whatsapp.ts`, `db.ts` |
| 24 | `src/services/followup.service.test.ts` | Vitest with mocks: replied, opted out, no consent, suspended, already sent. | `followup.service.ts` |

## الأسبوع 5 — المستخدمون والأمان
| # | الملف المستهدف | الهدف | المراجع |
|---|---|---|---|
| 25 | `src/lib/supabase/server.ts`, `src/proxy.ts` | SSR cookie client; refresh session; redirect guests from /dashboard. | `env.ts`, official Supabase SSR snippet |
| 26 | `src/app/login/page.tsx`, `src/app/login/actions.ts` | Email/password sign up and sign in. | `server.ts` |
| 27 | `src/services/tenant-context.ts`, `src/services/dashboard.service.ts` | Tenant from logged-in user; dashboard reads use the user client so RLS applies. Recheck server actions. | `server.ts`, `db.ts` |
| 28 | `src/app/onboarding/page.tsx`, `src/app/onboarding/actions.ts` | Create tenant + Elementor source with random token; show webhook URL once. | `admin.ts`, `server.ts`, `crypto.ts` |
| 29 | `src/services/billing.service.ts`, `src/services/welcome.service.ts` | canSend(tenant): block suspended (welcome and follow-up share the sender). | `db.ts`, `followup.service.ts` |
| 30 | `src/app/admin/page.tsx`, `src/app/admin/actions.ts` | Only ADMIN_USER_ID (check in page AND action) changes billing_status. | `admin.ts`, `server.ts`, `db.ts` |

**بعد المهمة 30:** 👤 أنشئ حسابين وتأكد يدويًا أن أحدهما لا يرى بيانات الآخر.

## الأسبوع 6 — اللغات والنشر
next-intl **بدون** توجيه حسب اللغة (cookie)، حتى لا تنقل الملفات.
| # | الملف المستهدف | الهدف | المراجع |
|---|---|---|---|
| 31 | `src/i18n/request.ts`, `next.config.ts` | Add next-intl without i18n routing; locale from cookie, default he. | official next-intl snippet |
| 32 | `messages/en.json`, `messages/ar.json` | Keys for dashboard and settings text. | `dashboard/page.tsx`, `settings/page.tsx` |
| 33 | `messages/he.json`, `src/components/LocaleSwitcher.tsx` | Hebrew strings (review them yourself) and cookie switcher. | `en.json`, `request.ts` |
| 34 | `src/app/layout.tsx` | Set lang and dir (rtl for he/ar), provider, switcher. | `request.ts`, `LocaleSwitcher.tsx` |
| 35 | `src/app/dashboard/page.tsx`, `src/app/dashboard/settings/page.tsx` | Replace hardcoded strings with translations. | `en.json` |
| 36 👤 | `README.md` | Delete dev route, deploy to Vercel, update webhook URLs, add diagram and demo video. | `ARCHITECTURE.md` |

| 36 | `README.md` | Portfolio-grade README: Business value, Tech Stack, ASCII Architecture diagram, Engineering decisions (Atomic lock, RLS, Encryption), Setup guide, and Live Demo placeholder. | `ARCHITECTURE.md`, `schema.sql` |

**أيام الاحتياط:** ترجمة الجدول وشاشتي الدخول والتسجيل، وإصلاح الأخطاء.
