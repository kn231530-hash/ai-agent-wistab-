-- WISTAB AI: initial multi-business foundation.
-- Apply only to the Supabase project explicitly selected by the project owner.
create extension if not exists pgcrypto;

create schema if not exists private;

create type public.business_role as enum ('owner', 'admin', 'manager', 'staff', 'accountant', 'viewer');

create table public.business_categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name_en text not null,
  name_ur text,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  category_id uuid references public.business_categories(id),
  description text,
  phone text,
  email text,
  website text,
  address text,
  district text,
  region text not null default 'Gilgit-Baltistan',
  country text not null default 'Pakistan',
  owner_user_id uuid not null references auth.users(id) on delete restrict,
  directory_visible boolean not null default false,
  verification_status text not null default 'pending'
    check (verification_status in ('pending', 'verified', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.business_members (
  business_id uuid not null references public.businesses(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.business_role not null default 'staff',
  is_active boolean not null default true,
  joined_at timestamptz not null default now(),
  primary key (business_id, user_id)
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  sku text,
  name text not null,
  description text,
  unit text not null default 'piece',
  sale_price_paisa bigint not null default 0 check (sale_price_paisa >= 0),
  cost_price_paisa bigint not null default 0 check (cost_price_paisa >= 0),
  quantity_on_hand numeric(14,3) not null default 0,
  low_stock_threshold numeric(14,3) not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (business_id, sku)
);

create index businesses_directory_idx
  on public.businesses (district, category_id)
  where directory_visible = true and verification_status = 'verified';
create index products_business_idx on public.products (business_id, name);
create index business_members_user_idx on public.business_members (user_id, business_id)
  where is_active = true;

-- Private helpers keep security-definer functions outside exposed API schemas.
create or replace function private.is_business_member(target_business_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.business_members m
    where m.business_id = target_business_id
      and m.user_id = (select auth.uid())
      and m.is_active = true
  );
$$;

create or replace function private.can_manage_business_members(target_business_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.businesses b
    where b.id = target_business_id and b.owner_user_id = (select auth.uid())
  ) or exists (
    select 1 from public.business_members m
    where m.business_id = target_business_id
      and m.user_id = (select auth.uid())
      and m.is_active = true
      and m.role in ('owner', 'admin')
  );
$$;

revoke all on function private.is_business_member(uuid) from public, anon;
revoke all on function private.can_manage_business_members(uuid) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.is_business_member(uuid) to authenticated;
grant execute on function private.can_manage_business_members(uuid) to authenticated;

-- Only trusted service-role requests may change verification/publication fields.
create or replace function private.guard_business_verification_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role'
     and (
       new.verification_status is distinct from old.verification_status
       or new.directory_visible is distinct from old.directory_visible
     ) then
    raise exception 'Only an authorized administrator can change listing verification or directory visibility';
  end if;
  return new;
end;
$$;

revoke all on function private.guard_business_verification_fields() from public, anon, authenticated;

create trigger businesses_guard_verification
before update on public.businesses
for each row execute function private.guard_business_verification_fields();

alter table public.business_categories enable row level security;
alter table public.businesses enable row level security;
alter table public.business_members enable row level security;
alter table public.products enable row level security;

create policy "Anyone can read active categories"
  on public.business_categories for select
  using (is_active = true);

create policy "Public can read verified directory listings"
  on public.businesses for select
  using (directory_visible = true and verification_status = 'verified');

create policy "Members can read their businesses"
  on public.businesses for select
  to authenticated
  using (owner_user_id = (select auth.uid()) or (select private.is_business_member(id)));

create policy "Authenticated users can submit a business"
  on public.businesses for insert
  to authenticated
  with check (owner_user_id = (select auth.uid()) and verification_status = 'pending' and directory_visible = false);

create policy "Owners and admins can update business profile"
  on public.businesses for update
  to authenticated
  using (
    owner_user_id = (select auth.uid())
    or exists (
      select 1 from public.business_members m
      where m.business_id = id and m.user_id = (select auth.uid())
        and m.is_active = true and m.role in ('owner', 'admin')
    )
  )
  with check (
    owner_user_id = (select auth.uid())
    or exists (
      select 1 from public.business_members m
      where m.business_id = id and m.user_id = (select auth.uid())
        and m.is_active = true and m.role in ('owner', 'admin')
    )
  );

create policy "Users can read their own memberships"
  on public.business_members for select
  to authenticated
  using (user_id = (select auth.uid()) or (select private.is_business_member(business_id)));

create policy "Business owners and admins can manage memberships"
  on public.business_members for all
  to authenticated
  using ((select private.can_manage_business_members(business_id)))
  with check ((select private.can_manage_business_members(business_id)));

create policy "Members can read products"
  on public.products for select
  to authenticated
  using (
    (select private.is_business_member(business_id))
    or exists (
      select 1 from public.businesses b
      where b.id = business_id and b.owner_user_id = (select auth.uid())
    )
  );

create policy "Managers and staff can manage products"
  on public.products for all
  to authenticated
  using (
    exists (
      select 1 from public.business_members m
      where m.business_id = public.products.business_id and m.user_id = (select auth.uid())
        and m.is_active = true and m.role in ('owner', 'admin', 'manager', 'staff')
    )
    or exists (
      select 1 from public.businesses b
      where b.id = business_id and b.owner_user_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.business_members m
      where m.business_id = public.products.business_id and m.user_id = (select auth.uid())
        and m.is_active = true and m.role in ('owner', 'admin', 'manager', 'staff')
    )
    or exists (
      select 1 from public.businesses b
      where b.id = business_id and b.owner_user_id = (select auth.uid())
    )
  );

insert into public.business_categories (slug, name_en, name_ur, sort_order) values
 ('retail', 'General Retail', 'General Store', 10),
 ('grocery', 'Grocery & Supermarket', 'Kiryana / Supermarket', 20),
 ('bakery', 'Bakery', 'Bakery', 30),
 ('restaurant-cafe', 'Restaurant & Cafe', 'Restaurant / Cafe', 40),
 ('hotel', 'Hotel', 'Hotel', 50),
 ('hostel', 'Hostel', 'Hostel', 60),
 ('shopping-mall', 'Shopping Mall', 'Shopping Mall', 70),
 ('wholesale', 'Wholesale', 'Wholesale', 80),
 ('pharmacy', 'Pharmacy', 'Medical Store', 90),
 ('clothing', 'Clothing & Fashion', 'Kapray / Fashion', 100),
 ('electronics', 'Electronics', 'Electronics', 110),
 ('hardware', 'Hardware & Building Materials', 'Hardware', 120),
 ('construction', 'Construction', 'Construction', 130),
 ('manufacturing', 'Manufacturing & Industry', 'Factory / Industry', 140),
 ('agriculture', 'Agriculture & Livestock', 'Zaraat / Maweshi', 150),
 ('transport', 'Transport & Logistics', 'Transport', 160),
 ('tourism', 'Tourism & Travel', 'Tourism / Travel', 170),
 ('real-estate', 'Real Estate', 'Property', 180),
 ('education', 'Education', 'Education', 190),
 ('healthcare', 'Healthcare', 'Healthcare', 200),
 ('professional-services', 'Professional Services', 'Professional Services', 210),
 ('other', 'Other', 'Other', 999)
on conflict (slug) do nothing;
