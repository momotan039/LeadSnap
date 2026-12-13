-- LeadSnap schema. Run once in the Supabase SQL Editor on an empty project.
begin;

create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references auth.users(id) on delete cascade,
  business_name text not null,
  whatsapp_phone_number_id text unique,
  welcome_template_name text,
  followup_template_name text,
  template_language text not null default 'he',
  language_preference text not null default 'he'
    check (language_preference in ('he','ar','en')),
  billing_status text not null default 'trial'
    check (billing_status in ('trial','active','suspended')),
  created_at timestamptz not null default now()
);

-- Secrets: server only (no grants and no policies for browser roles)
create table public.tenant_secrets (
  tenant_id uuid primary key references public.tenants(id) on delete cascade,
  whatsapp_access_token_enc text not null
);

create table public.integration_sources (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  source_type text not null check (source_type in ('elementor','facebook_ads')),
  meta_page_id text unique,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, tenant_id),
  check (source_type <> 'facebook_ads' or meta_page_id is not null)
);

create table public.source_secrets (
  source_id uuid primary key references public.integration_sources(id) on delete cascade,
  webhook_secret_hash text,      -- SHA-256 of the Elementor webhook token
  meta_page_token_enc text
);

create table public.leads (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  source_id uuid,
  external_id text,              -- Meta leadgen_id
  lead_name text,
  lead_phone text not null check (lead_phone ~ '^[1-9][0-9]{7,14}$'),
  wa_bsuid text,                 -- WhatsApp business-scoped user id
  status text not null default 'new'
    check (status in ('new','contacted','replied','failed','opted_out')),
  lead_replied boolean not null default false,
  consent_at timestamptz,
  welcome_sent_at timestamptz,
  follow_up_scheduled_at timestamptz,
  follow_up_sent_at timestamptz,
  created_at timestamptz not null default now(),
  unique (id, tenant_id),
  unique (tenant_id, lead_phone),
  foreign key (source_id, tenant_id)
    references public.integration_sources (id, tenant_id)
    on delete set null (source_id)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  lead_id uuid not null,
  direction text not null check (direction in ('inbound','outbound')),
  kind text not null check (kind in ('welcome','followup','reply')),
  wamid text unique,
  status text check (status in ('sent','delivered','read','failed','received')),
  error_code text,
  body text,
  created_at timestamptz not null default now(),
  foreign key (lead_id, tenant_id)
    references public.leads (id, tenant_id) on delete cascade
);

create index leads_tenant_created_idx on public.leads (tenant_id, created_at desc);
create index leads_tenant_bsuid_idx on public.leads (tenant_id, wa_bsuid) where wa_bsuid is not null;
create index sources_tenant_idx on public.integration_sources (tenant_id);
create index messages_lead_idx on public.messages (lead_id, created_at);
create index messages_tenant_idx on public.messages (tenant_id);

alter table public.tenants enable row level security;
alter table public.tenant_secrets enable row level security;
alter table public.integration_sources enable row level security;
alter table public.source_secrets enable row level security;
alter table public.leads enable row level security;
alter table public.messages enable row level security;

-- Grants (required for the Data API), least privilege
revoke all on public.tenants, public.tenant_secrets, public.integration_sources,
  public.source_secrets, public.leads, public.messages from anon, authenticated;

grant all on public.tenants, public.tenant_secrets, public.integration_sources,
  public.source_secrets, public.leads, public.messages to service_role;

grant select on public.tenants, public.integration_sources,
  public.leads, public.messages to authenticated;

-- billing_status, owner_id and phone_number_id are NOT user-editable
grant update (business_name, language_preference, template_language,
  welcome_template_name, followup_template_name) on public.tenants to authenticated;

create policy tenants_select on public.tenants for select to authenticated
  using (owner_id = (select auth.uid()));

create policy tenants_update on public.tenants for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy sources_select on public.integration_sources for select to authenticated
  using (tenant_id in (select id from public.tenants where owner_id = (select auth.uid())));

create policy leads_select on public.leads for select to authenticated
  using (tenant_id in (select id from public.tenants where owner_id = (select auth.uid())));

create policy messages_select on public.messages for select to authenticated
  using (tenant_id in (select id from public.tenants where owner_id = (select auth.uid())));

commit;
