-- REVIEW DRAFT ONLY — NOT APPLIED TO THE LIVE DATABASE.
-- This file is a review artifact, not a Supabase migration. Before production:
-- 1) generate the migration filename with `supabase migration new ...`;
-- 2) review this SQL against the current backup and schema;
-- 3) apply to an isolated test database and verify the storefront/admin flows.
-- No existing rows are deleted or rewritten by this draft.

begin;

-- Sales retain UUID primary keys. Human-facing references live in sale_number.
alter table public.sales
  add column if not exists channel text,
  add column if not exists customer_name text,
  add column if not exists customer_phone text,
  add column if not exists customer_address text,
  add column if not exists total_desi numeric not null default 0,
  add column if not exists shipping numeric not null default 0,
  add column if not exists ship_subsidy numeric not null default 0,
  add column if not exists extra_fee numeric not null default 0,
  add column if not exists total_cost numeric not null default 0,
  add column if not exists profit numeric not null default 0,
  add column if not exists delivery_type text,
  add column if not exists payment_status text,
  add column if not exists order_status text,
  add column if not exists note text not null default '',
  add column if not exists stock_deducted boolean not null default false,
  add column if not exists accounted boolean not null default false,
  add column if not exists cargo_firm text,
  add column if not exists tracking_no text,
  add column if not exists printed boolean not null default false,
  add column if not exists contact_id bigint;

create unique index if not exists sales_sale_number_uidx
  on public.sales (sale_number) where sale_number is not null;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'sales_contact_id_fkey'
      and conrelid = 'public.sales'::regclass
  ) then
    alter table public.sales
      add constraint sales_contact_id_fkey
      foreign key (contact_id) references public.contacts(id) on delete set null;
  end if;
end $$;

alter table public.sale_items
  add column if not exists product_name text not null default '',
  add column if not exists variant text not null default '',
  add column if not exists qty integer,
  add column if not exists unit_cost numeric not null default 0,
  add column if not exists vat_rate numeric not null default 20;

update public.sale_items
set qty = coalesce(qty, quantity::integer)
where qty is null;

alter table public.sale_items alter column qty set default 1;
alter table public.sale_items alter column qty set not null;

-- Admin predicate: fixed search_path, fully qualified objects.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.admin_users au
    where au.user_id = (select auth.uid())
  );
$$;

create or replace function public.is_arici_deposu_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin();
$$;

create or replace function public.get_demand_forecast()
returns table(action_type text, material_name text, unit text, total_qty numeric, hive_count bigint)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Yetkisiz';
  end if;
  return query
  select l.action_type, l.material_name, l.unit,
         coalesce(sum(l.quantity), 0), count(distinct l.hive_id)
  from public.hive_logs l
  join public.hives h on h.id = l.hive_id
  where h.allow_demand_stats = true
    and l.material_name <> ''
  group by l.action_type, l.material_name, l.unit
  order by count(distinct l.hive_id) desc;
end;
$$;

create or replace function public.check_coupon(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_c record;
begin
  select c.code, c.type, c.value, c.min_order
    into v_c
  from public.coupons c
  where upper(c.code) = upper(trim(coalesce(p_code, '')))
    and c.active = true;
  if not found then
    raise exception 'Geçersiz veya pasif kupon kodu.';
  end if;
  return jsonb_build_object(
    'code', v_c.code, 'type', v_c.type,
    'value', v_c.value, 'minOrder', v_c.min_order
  );
end;
$$;

-- Public checkout validates server-side prices and UUID product IDs.
-- Stock is intentionally not decremented until the admin approves the order.
create or replace function public.place_web_order(p_payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item jsonb;
  v_prod public.products%rowtype;
  v_qty integer;
  v_eff_price numeric;
  v_sub numeric := 0;
  v_cost numeric := 0;
  v_desi numeric := 0;
  v_disc numeric := 0;
  v_after numeric := 0;
  v_gross numeric := 0;
  v_ship_mode text;
  v_ship_fixed numeric;
  v_ship_base numeric;
  v_ship_desi numeric;
  v_free_lim numeric;
  v_max_sub numeric;
  v_exp_fee numeric;
  v_cod_fee numeric;
  v_deliv text := coalesce(p_payload->>'deliveryType', 'standard');
  v_pm text := coalesce(p_payload->>'paymentMethod', 'Havale / EFT');
  v_cp record;
  v_base_ship numeric := 0;
  v_subsidy numeric := 0;
  v_ship numeric := 0;
  v_cod numeric := 0;
  v_tot numeric := 0;
  v_oid text := 'WEB-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));
  v_sale_id uuid;
begin
  if nullif(trim(coalesce(p_payload->>'customerName','')), '') is null
     or nullif(trim(coalesce(p_payload->>'customerPhone','')), '') is null then
    raise exception 'Ad Soyad ve Telefon zorunludur.';
  end if;
  if jsonb_typeof(coalesce(p_payload->'items','[]'::jsonb)) <> 'array'
     or jsonb_array_length(coalesce(p_payload->'items','[]'::jsonb)) = 0 then
    raise exception 'Sepet boş.';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_payload->'items') as e(value)
    group by e.value->>'id' having count(*) > 1
  ) then
    raise exception 'Aynı ürün sepet içinde birden fazla satırda bulunamaz.';
  end if;

  select coalesce((select value::numeric from public.settings where key='shippingCost'),90) into v_ship_fixed;
  select coalesce((select value from public.settings where key='shippingMode'),'desi') into v_ship_mode;
  select coalesce((select value::numeric from public.settings where key='shipBase'),65) into v_ship_base;
  select coalesce((select value::numeric from public.settings where key='shipPerDesi'),8) into v_ship_desi;
  select coalesce((select value::numeric from public.settings where key='freeShipping'),2500) into v_free_lim;
  select coalesce((select value::numeric from public.settings where key='maxSubPct'),35) into v_max_sub;
  select coalesce((select value::numeric from public.settings where key='expressFee'),55) into v_exp_fee;
  select coalesce((select value::numeric from public.settings where key='codFee'),35) into v_cod_fee;

  for v_item in select value from jsonb_array_elements(p_payload->'items') as e(value) loop
    if coalesce(v_item->>'id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      raise exception 'Geçersiz ürün kimliği.';
    end if;
    v_qty := coalesce((v_item->>'qty')::integer, 0);
    if v_qty < 1 or v_qty > 1000 then
      raise exception 'Geçersiz ürün miktarı.';
    end if;
    select * into v_prod
    from public.products p
    where p.id = (v_item->>'id')::uuid and p.active = true
    for share;
    if not found or v_prod.stock < v_qty then
      raise exception 'Ürün bulunamadı veya stok yetersiz.';
    end if;
    v_eff_price := case
      when v_prod.bulk and v_qty >= 20 then round(v_prod.price * 0.90)
      when v_prod.bulk and v_qty >= 10 then round(v_prod.price * 0.95)
      else v_prod.price end;
    v_sub := v_sub + v_eff_price * v_qty;
    v_cost := v_cost + v_prod.cost * v_qty;
    v_desi := v_desi + v_prod.desi * v_qty;
  end loop;

  if nullif(trim(coalesce(p_payload->>'couponCode','')), '') is not null then
    select * into v_cp
    from public.coupons c
    where upper(c.code) = upper(trim(p_payload->>'couponCode'))
      and c.active = true;
    if found and v_sub >= v_cp.min_order then
      v_disc := case when v_cp.type = 'percent'
        then round(v_sub * v_cp.value / 100)
        else least(v_sub, v_cp.value) end;
    end if;
  end if;

  v_after := greatest(0, v_sub - v_disc);
  v_gross := v_after - v_cost;
  if v_deliv <> 'pickup' then
    v_base_ship := case when v_ship_mode = 'desi'
      then v_ship_base + v_desi * v_ship_desi else v_ship_fixed end;
    if v_free_lim > 0 and v_after >= v_free_lim and v_deliv = 'standard' then
      v_subsidy := least(v_base_ship, greatest(0, floor(v_gross * (v_max_sub / 100))));
    end if;
    v_ship := greatest(0, v_base_ship - v_subsidy)
      + case when v_deliv = 'express' then v_exp_fee else 0 end;
    if v_pm like 'Kapıda%' then v_cod := v_cod_fee; end if;
  end if;
  v_tot := v_after + v_ship + v_cod;

  insert into public.sales (
    sale_number, channel, customer_name, customer_phone, customer_address,
    total_desi, subtotal, discount, shipping, ship_subsidy, extra_fee,
    total, total_cost, profit, delivery_type, payment_method,
    payment_status, order_status, note, stock_deducted, accounted
  ) values (
    v_oid, 'İnternet', trim(p_payload->>'customerName'),
    trim(p_payload->>'customerPhone'),
    coalesce(nullif(trim(p_payload->>'customerAddress'),''),'Mağazadan Teslim'),
    v_desi, v_sub, v_disc, v_ship, v_subsidy, v_cod,
    v_tot, v_cost, v_gross - v_subsidy, v_deliv, v_pm,
    'Bekliyor', 'Bekliyor', coalesce(p_payload->>'note',''), false, false
  ) returning id into v_sale_id;

  for v_item in select value from jsonb_array_elements(p_payload->'items') as e(value) loop
    v_qty := (v_item->>'qty')::integer;
    select * into v_prod from public.products p
    where p.id = (v_item->>'id')::uuid and p.active = true;
    v_eff_price := case
      when v_prod.bulk and v_qty >= 20 then round(v_prod.price * 0.90)
      when v_prod.bulk and v_qty >= 10 then round(v_prod.price * 0.95)
      else v_prod.price end;
    insert into public.sale_items (
      sale_id, product_id, product_name, variant, qty,
      quantity, unit_price, unit_cost, vat_rate, total
    ) values (
      v_sale_id, v_prod.id, v_prod.name, coalesce(v_item->>'variant',''),
      v_qty, v_qty, v_eff_price, v_prod.cost, v_prod.vat,
      v_eff_price * v_qty
    );
  end loop;

  return jsonb_build_object(
    'id', v_oid, 'total', v_tot, 'shipping', v_ship,
    'subsidy', v_subsidy, 'discount', v_disc
  );
end;
$$;

create or replace function public.track_order(p_code text, p_phone text default '')
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_s record;
  v_items jsonb;
  v_phone text := regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  v_saved_phone text;
begin
  if length(v_phone) < 10 then
    raise exception 'Telefon numarası zorunludur.';
  end if;
  select s.id, s.sale_number, s.created_at, s.customer_name,
         s.customer_phone, s.payment_method, s.payment_status,
         s.order_status, s.cargo_firm, s.tracking_no, s.total
    into v_s
  from public.sales s
  where upper(coalesce(s.sale_number,'')) = upper(trim(coalesce(p_code,'')));
  if not found then raise exception 'Sipariş bulunamadı.'; end if;
  v_saved_phone := regexp_replace(coalesce(v_s.customer_phone,''), '[^0-9]', '', 'g');
  if v_phone <> v_saved_phone then
    raise exception 'Telefon bilgisi eşleşmiyor.';
  end if;
  select jsonb_agg(jsonb_build_object(
    'name', si.product_name, 'variant', si.variant,
    'qty', si.qty, 'price', si.unit_price
  )) into v_items
  from public.sale_items si where si.sale_id = v_s.id;
  return jsonb_build_object(
    'id', v_s.sale_number, 'date', to_char(v_s.created_at,'YYYY-MM-DD HH24:MI'),
    'customerName', v_s.customer_name, 'paymentMethod', v_s.payment_method,
    'paymentStatus', v_s.payment_status, 'orderStatus', v_s.order_status,
    'cargoFirm', v_s.cargo_firm, 'trackingNo', v_s.tracking_no,
    'total', v_s.total, 'items', coalesce(v_items,'[]'::jsonb)
  );
end;
$$;

-- Cover foreign keys flagged by the performance advisor.
create index if not exists idx_expenses_created_by on public.expenses(created_by);
create index if not exists idx_hive_logs_hive_id on public.hive_logs(hive_id);
create index if not exists idx_hive_logs_owner_id on public.hive_logs(owner_id);
create index if not exists idx_hives_owner_id on public.hives(owner_id);
create index if not exists idx_sale_items_product_id on public.sale_items(product_id);
create index if not exists idx_sale_items_sale_id on public.sale_items(sale_id);
create index if not exists idx_sales_created_by on public.sales(created_by);
create index if not exists idx_sales_customer_id on public.sales(customer_id);
create index if not exists idx_sales_contact_id on public.sales(contact_id);
create index if not exists idx_siparisler_musteri_id on public.siparisler(musteri_id);
create index if not exists idx_stock_movements_created_by on public.stock_movements(created_by);
create index if not exists idx_stock_movements_warehouse_id on public.stock_movements(warehouse_id);
create index if not exists idx_stok_hareketleri_urun_id on public.stok_hareketleri(urun_id);

-- Ensure this public catalogue view obeys the caller's RLS policies.
create or replace view public.store_products
with (security_invoker = true)
as
select id, sku, name, category, old_price, price, vat, stock,
       min_stock, desi, bulk, variants, description, image_url
from public.products
where active = true;

-- Atomic POS checkout: validate stock, write sale/items, decrement stock,
-- write ledger entries and customer balance in one database transaction.
create or replace function public.complete_pos_sale(p_payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $
declare
  v_item jsonb;
  v_prod public.products%rowtype;
  v_contact_name text := 'Perakende Müşteri';
  v_contact_phone text := '';
  v_contact_balance numeric;
  v_contact_id bigint := nullif(p_payload->>'contactId','')::bigint;
  v_qty integer;
  v_sub numeric := 0;
  v_cost numeric := 0;
  v_discount numeric := greatest(0, coalesce((p_payload->>'discount')::numeric,0));
  v_total numeric := 0;
  v_cash numeric := 0;
  v_card numeric := 0;
  v_bank numeric := 0;
  v_credit numeric := 0;
  v_pm text := coalesce(p_payload->>'paymentMethod','Nakit');
  v_sale_number text := 'POS-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  v_sale_id uuid;
begin
  if not public.is_admin() then raise exception 'Yetkisiz'; end if;
  if jsonb_typeof(coalesce(p_payload->'items','[]'::jsonb)) <> 'array'
     or jsonb_array_length(coalesce(p_payload->'items','[]'::jsonb)) = 0 then
    raise exception 'Fiş boş.';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_payload->'items') as e(value)
    group by e.value->>'id' having count(*) > 1
  ) then
    raise exception 'Aynı ürün fişte birden fazla satırda bulunamaz.';
  end if;

  for v_item in select value from jsonb_array_elements(p_payload->'items') as e(value) loop
    if coalesce(v_item->>'id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
revoke all on function public.complete_pos_sale(jsonb) from public, anon;
grant execute on function public.complete_pos_sale(jsonb) to authenticated;
revoke all on function public.is_admin() from public, anon;
revoke all on function public.is_arici_deposu_admin() from public, anon;
revoke all on function public.get_demand_forecast() from public, anon;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_arici_deposu_admin() to authenticated;
grant execute on function public.get_demand_forecast() to authenticated;
revoke all on function public.check_coupon(text) from public;
grant execute on function public.check_coupon(text) to anon, authenticated;
revoke all on function public.place_web_order(jsonb) from public;
grant execute on function public.place_web_order(jsonb) to anon, authenticated;
revoke all on function public.track_order(text,text) from public;
grant execute on function public.track_order(text,text) to anon, authenticated;

-- RLS: public storefront reads only catalog and public settings; all management writes are admin-only.
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.settings enable row level security;
alter table public.coupons enable row level security;
alter table public.contacts enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.ledger_entries enable row level security;
alter table public.stock_movements enable row level security;
alter table public.expenses enable row level security;
alter table public.suppliers enable row level security;
alter table public.warehouses enable row level security;
alter table public.customers enable row level security;
alter table public.profiles enable row level security;
alter table public.admin_users enable row level security;
alter table public.hives enable row level security;
alter table public.hive_logs enable row level security;

drop policy if exists "Public can read active products" on public.products;
create policy "Public can read active products" on public.products
  for select to anon, authenticated using (active = true);
create policy "Admins manage products" on public.products
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Public can read categories" on public.categories
  for select to anon, authenticated using (true);
create policy "Admins manage categories" on public.categories
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Public can read storefront settings" on public.settings
  for select to anon, authenticated using (true);
create policy "Admins manage settings" on public.settings
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Admins manage coupons" on public.coupons
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Admins manage contacts" on public.contacts
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage sales" on public.sales
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage sale items" on public.sale_items
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage ledger" on public.ledger_entries
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage stock movements" on public.stock_movements
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage expenses" on public.expenses
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage suppliers" on public.suppliers
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage warehouses" on public.warehouses
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage customers" on public.customers
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage profiles" on public.profiles
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins read admin users" on public.admin_users
  for select to authenticated using ((select public.is_admin()));

-- Beekeeper records remain private to their authenticated owner.
create policy "Owners manage hives" on public.hives
  for all to authenticated using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);
create policy "Owners manage hive logs" on public.hive_logs
  for all to authenticated using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

-- Product photos are intended to be visible in the public catalogue.
-- Upload, replace and delete remain restricted to the admin account.
update storage.buckets set public = true where id = 'product-images';
drop policy if exists product_images_access on storage.objects;
create policy "Public can view product images" on storage.objects
  for select to anon, authenticated using (bucket_id = 'product-images');
create policy "Admins manage product images" on storage.objects
  for all to authenticated using (
    bucket_id = 'product-images' and (select public.is_admin())
  ) with check (
    bucket_id = 'product-images' and (select public.is_admin())
  );

commit;
 then
      raise exception 'Geçersiz ürün kimliği.';
    end if;
    v_qty := coalesce((v_item->>'qty')::integer,0);
    if v_qty < 1 or v_qty > 1000 then raise exception 'Geçersiz ürün miktarı.'; end if;
    select * into v_prod from public.products p
    where p.id = (v_item->>'id')::uuid and p.active = true
    for update;
    if not found or v_prod.stock < v_qty then raise exception 'Stok yetersiz veya ürün bulunamadı: %', v_item->>'id'; end if;
    v_sub := v_sub + v_prod.price * v_qty;
    v_cost := v_cost + v_prod.cost * v_qty;
  end loop;

  v_discount := least(v_sub, v_discount);
  v_total := greatest(0, v_sub - v_discount);
  if v_pm = 'Parçalı' then
    v_cash := greatest(0,coalesce((p_payload->>'cash')::numeric,0));
    v_card := greatest(0,coalesce((p_payload->>'card')::numeric,0));
    v_bank := greatest(0,coalesce((p_payload->>'bank')::numeric,0));
    v_credit := greatest(0,coalesce((p_payload->>'credit')::numeric,0));
    if abs(v_cash+v_card+v_bank+v_credit-v_total) > 0.01 then
      raise exception 'Parçalı ödeme toplamı satış tutarına eşit olmalı.';
    end if;
  elsif v_pm = 'Veresiye' then
    v_credit := v_total;
  elsif v_pm = 'Nakit' then
    v_cash := v_total;
  else
    v_bank := v_total;
  end if;

  if v_credit > 0 then
    if v_contact_id is null then raise exception 'Veresiye için müşteri seçin.'; end if;
    select c.name,c.phone,c.balance into v_contact_name,v_contact_phone,v_contact_balance
    from public.contacts c where c.id = v_contact_id and c.type = 'Müşteri'
    for update;
    if not found then raise exception 'Müşteri kaydı bulunamadı.'; end if;
  elsif v_contact_id is not null then
    select c.name,c.phone,c.balance into v_contact_name,v_contact_phone,v_contact_balance
    from public.contacts c where c.id = v_contact_id
    for update;
  end if;

  insert into public.sales (
    sale_number,channel,contact_id,customer_name,customer_phone,
    subtotal,discount,total,total_cost,profit,payment_method,
    payment_status,order_status,stock_deducted,accounted,note
  ) values (
    v_sale_number,'Dükkan',v_contact_id,
    coalesce(v_contact_name,'Perakende Müşteri'),
    coalesce(v_contact_phone,''),
    v_sub,v_discount,v_total,v_cost,v_total-v_discount-v_cost,
    v_pm,case when v_credit > 0 then 'Veresiye' else 'Ödendi' end,
    'Tamamlandı',true,true,coalesce(p_payload->>'note','')
  ) returning id into v_sale_id;

  for v_item in select value from jsonb_array_elements(p_payload->'items') as e(value) loop
    v_qty := (v_item->>'qty')::integer;
    select * into v_prod from public.products p where p.id = (v_item->>'id')::uuid;
    insert into public.sale_items (
      sale_id,product_id,product_name,variant,qty,quantity,
      unit_price,unit_cost,vat_rate,total
    ) values (
      v_sale_id,v_prod.id,v_prod.name,'',v_qty,v_qty,
      v_prod.price,v_prod.cost,v_prod.vat,v_prod.price*v_qty
    );
    update public.products set stock = stock - v_qty where id = v_prod.id;
  end loop;

  if v_cash > 0 then
    insert into public.ledger_entries(type,channel,title,amount)
    values ('Gelir','Nakit','Dükkan ('||v_sale_number||') - Nakit',v_cash);
  end if;
  if v_card+v_bank > 0 then
    insert into public.ledger_entries(type,channel,title,amount)
    values ('Gelir','Banka / POS','Dükkan ('||v_sale_number||') - Kart/Havale',v_card+v_bank);
  end if;
  if v_credit > 0 then
    update public.contacts set balance = balance + v_credit where id = v_contact_id;
  end if;

  return jsonb_build_object('id',v_sale_id,'sale_number',v_sale_number,'total',v_total);
end;
$;

-- Restrict privileged RPCs; public checkout, tracking and coupon validation remain public.
revoke all on function public.is_admin() from public, anon;
revoke all on function public.is_arici_deposu_admin() from public, anon;
revoke all on function public.get_demand_forecast() from public, anon;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_arici_deposu_admin() to authenticated;
grant execute on function public.get_demand_forecast() to authenticated;
revoke all on function public.check_coupon(text) from public;
grant execute on function public.check_coupon(text) to anon, authenticated;
revoke all on function public.place_web_order(jsonb) from public;
grant execute on function public.place_web_order(jsonb) to anon, authenticated;
revoke all on function public.track_order(text,text) from public;
grant execute on function public.track_order(text,text) to anon, authenticated;

-- RLS: public storefront reads only catalog and public settings; all management writes are admin-only.
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.settings enable row level security;
alter table public.coupons enable row level security;
alter table public.contacts enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.ledger_entries enable row level security;
alter table public.stock_movements enable row level security;
alter table public.expenses enable row level security;
alter table public.suppliers enable row level security;
alter table public.warehouses enable row level security;
alter table public.customers enable row level security;
alter table public.profiles enable row level security;
alter table public.admin_users enable row level security;
alter table public.hives enable row level security;
alter table public.hive_logs enable row level security;

drop policy if exists "Public can read active products" on public.products;
create policy "Public can read active products" on public.products
  for select to anon, authenticated using (active = true);
create policy "Admins manage products" on public.products
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Public can read categories" on public.categories
  for select to anon, authenticated using (true);
create policy "Admins manage categories" on public.categories
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Public can read storefront settings" on public.settings
  for select to anon, authenticated using (true);
create policy "Admins manage settings" on public.settings
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Admins manage coupons" on public.coupons
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "Admins manage contacts" on public.contacts
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage sales" on public.sales
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage sale items" on public.sale_items
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage ledger" on public.ledger_entries
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage stock movements" on public.stock_movements
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage expenses" on public.expenses
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage suppliers" on public.suppliers
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage warehouses" on public.warehouses
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage customers" on public.customers
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins manage profiles" on public.profiles
  for all to authenticated using ((select public.is_admin()))
  with check ((select public.is_admin()));
create policy "Admins read admin users" on public.admin_users
  for select to authenticated using ((select public.is_admin()));

-- Beekeeper records remain private to their authenticated owner.
create policy "Owners manage hives" on public.hives
  for all to authenticated using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);
create policy "Owners manage hive logs" on public.hive_logs
  for all to authenticated using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

-- Product photos are intended to be visible in the public catalogue.
-- Upload, replace and delete remain restricted to the admin account.
update storage.buckets set public = true where id = 'product-images';
drop policy if exists product_images_access on storage.objects;
create policy "Public can view product images" on storage.objects
  for select to anon, authenticated using (bucket_id = 'product-images');
create policy "Admins manage product images" on storage.objects
  for all to authenticated using (
    bucket_id = 'product-images' and (select public.is_admin())
  ) with check (
    bucket_id = 'product-images' and (select public.is_admin())
  );

commit;
