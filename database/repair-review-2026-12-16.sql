-- REVIEW DRAFT ONLY. NOT APPLIED TO THE LIVE DATABASE.
-- This script was rebuilt after the previous draft was found truncated/corrupted.
-- Review on an isolated database before production. No existing rows are deleted.

begin;

-- 1) Additive columns. UUID primary keys remain UUIDs; sale_number is the human reference.
alter table public.sales
  add column if not exists sale_number text,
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
  add column if not exists contact_id bigint,
  add column if not exists cash_amount numeric not null default 0,
  add column if not exists card_amount numeric not null default 0,
  add column if not exists bank_amount numeric not null default 0,
  add column if not exists credit_amount numeric not null default 0;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname='sales_contact_id_fkey'
      and conrelid='public.sales'::regclass
  ) then
    alter table public.sales add constraint sales_contact_id_fkey
      foreign key(contact_id) references public.contacts(id) on delete set null;
  end if;
end $$;

alter table public.sale_items
  add column if not exists product_name text not null default '',
  add column if not exists variant text not null default '',
  add column if not exists qty integer,
  add column if not exists unit_cost numeric not null default 0,
  add column if not exists vat_rate numeric not null default 20;

update public.sale_items set qty=quantity::integer where qty is null;
alter table public.sale_items alter column qty set default 1;
alter table public.sale_items alter column qty set not null;

-- 2) Admin predicate. Fixed search_path and schema-qualified references.
create or replace function public.is_admin()
returns boolean language sql stable security definer
set search_path=''
as $$
  select exists(select 1 from public.admin_users au where au.user_id=(select auth.uid()));
$$;

create or replace function public.is_arici_deposu_admin()
returns boolean language sql stable security definer
set search_path=''
as $$ select public.is_admin(); $$;

create or replace function public.get_demand_forecast()
returns table(action_type text, material_name text, unit text, total_qty numeric, hive_count bigint)
language plpgsql security definer set search_path=''
as $$
begin
  if not public.is_admin() then raise exception 'Yetkisiz'; end if;
  return query
    select l.action_type,l.material_name,l.unit,coalesce(sum(l.quantity),0),count(distinct l.hive_id)
    from public.hive_logs l
    join public.hives h on h.id=l.hive_id
    where h.allow_demand_stats=true and l.material_name<>''
    group by l.action_type,l.material_name,l.unit
    order by count(distinct l.hive_id) desc;
end;
$$;

create or replace function public.check_coupon(p_code text)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_c record;
begin
  select c.code,c.type,c.value,c.min_order into v_c
  from public.coupons c
  where upper(c.code)=upper(trim(coalesce(p_code,''))) and c.active=true;
  if not found then raise exception 'Geçersiz veya pasif kupon kodu.'; end if;
  return jsonb_build_object('code',v_c.code,'type',v_c.type,'value',v_c.value,'minOrder',v_c.min_order);
end;
$$;

-- 3) Public checkout. Server recalculates prices, shipping and discounts.
-- It records the order but reserves/decrements stock only on admin approval.
create or replace function public.place_web_order(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare
  v_item jsonb; v_prod public.products%rowtype; v_qty integer; v_stock_qty integer; v_price numeric;
  v_sub numeric:=0; v_cost numeric:=0; v_desi numeric:=0; v_disc numeric:=0;
  v_after numeric:=0; v_gross numeric:=0; v_ship_mode text; v_ship_fixed numeric;
  v_ship_base numeric; v_ship_desi numeric; v_free numeric; v_max_pct numeric;
  v_express numeric; v_cod_fee numeric; v_delivery text:=coalesce(p_payload->>'deliveryType','standard');
  v_payment text:=coalesce(p_payload->>'paymentMethod','Havale / EFT');
  v_coupon record; v_base_ship numeric:=0; v_subsidy numeric:=0;
  v_shipping numeric:=0; v_extra numeric:=0; v_total numeric:=0;
  v_sale_number text:='WEB-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,10));
  v_sale_id uuid;
begin
  if nullif(trim(coalesce(p_payload->>'customerName','')),'') is null
     or nullif(trim(coalesce(p_payload->>'customerPhone','')),'') is null then
    raise exception 'Ad Soyad ve Telefon zorunludur.';
  end if;
  if length(trim(p_payload->>'customerName'))>120
     or length(trim(p_payload->>'customerPhone'))>32
     or length(coalesce(p_payload->>'note',''))>1000
     or length(coalesce(p_payload->>'customerAddress',''))>1000 then
    raise exception 'Sipariş bilgileri izin verilen uzunluğu aşıyor.';
  end if;
  if length(regexp_replace(coalesce(p_payload->>'customerPhone',''),'[^0-9]','','g'))<10
     or length(regexp_replace(coalesce(p_payload->>'customerPhone',''),'[^0-9]','','g'))>15 then
    raise exception 'Geçerli bir telefon numarası girin.';
  end if;
  if coalesce(p_payload->>'deliveryType','standard') not in ('standard','express','pickup') then
    raise exception 'Geçersiz teslimat seçeneği.';
  end if;
  if coalesce(p_payload->>'paymentMethod','Havale / EFT') not in ('Havale / EFT','Kapıda Nakit','Kapıda Kredi Kartı','Online Kart (Talep)') then
    raise exception 'Geçersiz ödeme yöntemi.';
  end if;
  if coalesce(p_payload->>'deliveryType','standard')<>'pickup'
     and nullif(trim(coalesce(p_payload->>'customerAddress','')),'') is null then
    raise exception 'Teslimat adresi zorunludur.';
  end if;
  if jsonb_typeof(coalesce(p_payload->'items','[]'::jsonb))<>'array'
     or jsonb_array_length(coalesce(p_payload->'items','[]'::jsonb))=0 then
    raise exception 'Sepet boş.';
  end if;
  if jsonb_array_length(p_payload->'items')>50 then
    raise exception 'Sepette en fazla 50 farklı ürün olabilir.';
  end if;
  select coalesce((select value::numeric from public.settings where key='shippingCost'),90) into v_ship_fixed;
  select coalesce((select value from public.settings where key='shippingMode'),'desi') into v_ship_mode;
  select coalesce((select value::numeric from public.settings where key='shipBase'),65) into v_ship_base;
  select coalesce((select value::numeric from public.settings where key='shipPerDesi'),8) into v_ship_desi;
  select coalesce((select value::numeric from public.settings where key='freeShipping'),2500) into v_free;
  select coalesce((select value::numeric from public.settings where key='maxSubPct'),35) into v_max_pct;
  select coalesce((select value::numeric from public.settings where key='expressFee'),55) into v_express;
  select coalesce((select value::numeric from public.settings where key='codFee'),35) into v_cod_fee;

  for v_item in select value from jsonb_array_elements(p_payload->'items') e(value) loop
    if coalesce(v_item->>'id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      raise exception 'Geçersiz ürün kimliği.';
    end if;
    v_qty:=coalesce((v_item->>'qty')::integer,0);
    if v_qty<1 or v_qty>1000 then raise exception 'Geçersiz ürün miktarı.'; end if;
    select * into v_prod from public.products p
      where p.id=(v_item->>'id')::uuid and p.active=true for share;
    if not found then raise exception 'Ürün bulunamadı veya pasif.'; end if;
    select coalesce(sum((e.value->>'qty')::integer),0)::integer into v_stock_qty
      from jsonb_array_elements(p_payload->'items') e(value)
      where e.value->>'id'=v_item->>'id';
    if coalesce(v_prod.stock,0)<v_stock_qty or coalesce(v_prod.price,0)<=0 then
      raise exception 'Ürün bulunamadı, fiyatı geçersiz veya stok yetersiz.';
    end if;
    if nullif(v_item->>'variant','') is not null and
       not exists(select 1 from jsonb_array_elements_text(
         case when jsonb_typeof(coalesce(v_prod.variants,'[]'::jsonb))='array'
              then v_prod.variants else '[]'::jsonb end) v(value)
         where v.value=v_item->>'variant') then
      raise exception 'Ürün varyasyonu geçersiz.';
    end if;
    v_price:=case when v_prod.bulk and v_qty>=20 then round(v_prod.price*0.90)
                  when v_prod.bulk and v_qty>=10 then round(v_prod.price*0.95)
                  else v_prod.price end;
    v_sub:=v_sub+v_price*v_qty;
    v_cost:=v_cost+coalesce(v_prod.cost,0)*v_qty;
    v_desi:=v_desi+coalesce(v_prod.desi,1)*v_qty;
  end loop;

  if nullif(trim(coalesce(p_payload->>'couponCode','')),'') is not null then
    select * into v_coupon from public.coupons c
      where upper(c.code)=upper(trim(p_payload->>'couponCode')) and c.active=true;
    if not found then raise exception 'Kupon geçersiz veya pasif.'; end if;
    if v_sub<v_coupon.min_order then raise exception 'Kupon için sepet tutarı yetersiz.'; end if;
    v_disc:=case when v_coupon.type='percent' then round(v_sub*v_coupon.value/100)
                 else least(v_sub,v_coupon.value) end;
  end if;

  v_after:=greatest(0,v_sub-v_disc);
  v_gross:=v_after-v_cost;
  if v_delivery<>'pickup' then
    v_base_ship:=case when v_ship_mode='desi' then v_ship_base+v_desi*v_ship_desi else v_ship_fixed end;
    if v_free>0 and v_after>=v_free and v_delivery='standard' then
      v_subsidy:=least(v_base_ship,greatest(0,floor(v_gross*(v_max_pct/100))));
    end if;
    v_shipping:=greatest(0,v_base_ship-v_subsidy)+case when v_delivery='express' then v_express else 0 end;
    if v_payment like 'Kapıda%' then v_extra:=v_cod_fee; end if;
  end if;
  v_total:=v_after+v_shipping+v_extra;

  insert into public.sales(
    sale_number,channel,customer_name,customer_phone,customer_address,total_desi,
    subtotal,discount,shipping,ship_subsidy,extra_fee,total,total_cost,profit,
    delivery_type,payment_method,payment_status,order_status,status,note,stock_deducted,accounted
  ) values (
    v_sale_number,'İnternet',trim(p_payload->>'customerName'),trim(p_payload->>'customerPhone'),
    coalesce(nullif(trim(p_payload->>'customerAddress'),''),'Mağazadan Teslim'),v_desi,
    v_sub,v_disc,v_shipping,v_subsidy,v_extra,v_total,v_cost,v_gross-v_subsidy,
    v_delivery,v_payment,'Bekliyor','Bekliyor','pending',coalesce(p_payload->>'note',''),false,false
  ) returning id into v_sale_id;

  for v_item in select value from jsonb_array_elements(p_payload->'items') e(value) loop
    v_qty:=(v_item->>'qty')::integer;
    select * into v_prod from public.products p where p.id=(v_item->>'id')::uuid;
    v_price:=case when v_prod.bulk and v_qty>=20 then round(v_prod.price*0.90)
                  when v_prod.bulk and v_qty>=10 then round(v_prod.price*0.95)
                  else v_prod.price end;
    insert into public.sale_items(sale_id,product_id,product_name,variant,qty,quantity,unit_price,unit_cost,vat_rate,total)
    values(v_sale_id,v_prod.id,v_prod.name,coalesce(v_item->>'variant',''),v_qty,v_qty,
           v_price,coalesce(v_prod.cost,0),coalesce(v_prod.vat,20),v_price*v_qty);
  end loop;
  return jsonb_build_object('id',v_sale_number,'sale_number',v_sale_number,'total',v_total,
                            'shipping',v_shipping,'subsidy',v_subsidy,'discount',v_disc);
end;
$$;

create or replace function public.track_order(p_code text,p_phone text default '')
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_s record; v_items jsonb; v_phone text; v_saved_phone text;
begin
  v_phone:=regexp_replace(coalesce(p_phone,''),'[^0-9]','','g');
  if length(v_phone)<10 then raise exception 'Telefon numarası zorunludur.'; end if;
  select s.id,s.sale_number,s.created_at,s.customer_name,s.customer_phone,s.payment_method,
         s.payment_status,s.order_status,s.cargo_firm,s.tracking_no,s.total
    into v_s from public.sales s
    where upper(coalesce(s.sale_number,''))=upper(trim(coalesce(p_code,'')));
  if not found then raise exception 'Sipariş bulunamadı.'; end if;
  v_saved_phone:=regexp_replace(coalesce(v_s.customer_phone,''),'[^0-9]','','g');
  if right(v_phone,10)<>right(v_saved_phone,10) then raise exception 'Telefon bilgisi eşleşmiyor.'; end if;
  select jsonb_agg(jsonb_build_object('name',si.product_name,'variant',si.variant,'qty',si.qty,'price',si.unit_price))
    into v_items from public.sale_items si where si.sale_id=v_s.id;
  return jsonb_build_object('id',v_s.sale_number,'sale_number',v_s.sale_number,
    'date',to_char(v_s.created_at,'YYYY-MM-DD HH24:MI'),'customerName',v_s.customer_name,
    'paymentMethod',v_s.payment_method,'paymentStatus',v_s.payment_status,'orderStatus',v_s.order_status,
    'cargoFirm',v_s.cargo_firm,'trackingNo',v_s.tracking_no,'total',v_s.total,
    'items',coalesce(v_items,'[]'::jsonb));
end;
$$;

-- 4) Atomic POS transaction; UUIDs stay UUIDs and inventory/ledger changes commit together.
create or replace function public.complete_pos_sale(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare
  v_item jsonb; v_prod public.products%rowtype; v_qty integer;
  v_contact_id bigint:=nullif(p_payload->>'contactId','')::bigint;
  v_contact_name text:='Perakende Müşteri'; v_contact_phone text:=''; v_balance numeric;
  v_sub numeric:=0; v_cost numeric:=0; v_discount numeric:=greatest(0,coalesce((p_payload->>'discount')::numeric,0));
  v_total numeric:=0; v_cash numeric:=0; v_card numeric:=0; v_bank numeric:=0; v_credit numeric:=0;
  v_method text:=coalesce(p_payload->>'paymentMethod','Nakit');
  v_number text:='POS-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)); v_sale_id uuid;
begin
  if not public.is_admin() then raise exception 'Yetkisiz'; end if;
  if v_method not in ('Nakit','Kredi Kartı (POS)','Havale / EFT','Veresiye','Parçalı') then
    raise exception 'Geçersiz ödeme yöntemi.';
  end if;
  if jsonb_typeof(coalesce(p_payload->'items','[]'::jsonb))<>'array'
     or jsonb_array_length(coalesce(p_payload->'items','[]'::jsonb))=0 then raise exception 'Fiş boş.'; end if;
  if exists(select 1 from jsonb_array_elements(p_payload->'items') e(value)
            group by e.value->>'id' having count(*)>1) then raise exception 'Aynı ürün fişte birden fazla satırda bulunamaz.'; end if;

  for v_item in select value from jsonb_array_elements(p_payload->'items') e(value) loop
    if coalesce(v_item->>'id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'Geçersiz ürün kimliği.'; end if;
    v_qty:=coalesce((v_item->>'qty')::integer,0);
    if v_qty<1 or v_qty>1000 then raise exception 'Geçersiz miktar.'; end if;
    select * into v_prod from public.products p where p.id=(v_item->>'id')::uuid and p.active=true for update;
    if not found or coalesce(v_prod.stock,0)<v_qty or coalesce(v_prod.price,0)<=0 then
      raise exception 'Stok yetersiz, ürün bulunamadı veya fiyat geçersiz.';
    end if;
    v_sub:=v_sub+v_prod.price*v_qty; v_cost:=v_cost+coalesce(v_prod.cost,0)*v_qty;
  end loop;

  v_discount:=least(v_sub,v_discount); v_total:=greatest(0,v_sub-v_discount);
  if v_method='Parçalı' then
    v_cash:=greatest(0,coalesce((p_payload->>'cash')::numeric,0));
    v_card:=greatest(0,coalesce((p_payload->>'card')::numeric,0));
    v_bank:=greatest(0,coalesce((p_payload->>'bank')::numeric,0));
    v_credit:=greatest(0,coalesce((p_payload->>'credit')::numeric,0));
    if abs(v_cash+v_card+v_bank+v_credit-v_total)>0.01 then raise exception 'Parçalı ödeme toplamı satış tutarına eşit olmalı.'; end if;
  elsif v_method='Veresiye' then v_credit:=v_total;
  elsif v_method='Nakit' then v_cash:=v_total;
  else v_bank:=v_total; end if;

  if v_credit>0 then
    if v_contact_id is null then raise exception 'Veresiye için müşteri seçin.'; end if;
    select c.name,c.phone,c.balance into v_contact_name,v_contact_phone,v_balance
      from public.contacts c where c.id=v_contact_id and c.type='Müşteri' for update;
    if not found then raise exception 'Müşteri kaydı bulunamadı.'; end if;
  elsif v_contact_id is not null then
    select c.name,c.phone,c.balance into v_contact_name,v_contact_phone,v_balance
      from public.contacts c where c.id=v_contact_id and c.type='Müşteri' for update;
    if not found then raise exception 'Müşteri kaydı bulunamadı.'; end if;
  end if;

  insert into public.sales(sale_number,channel,contact_id,customer_name,customer_phone,subtotal,discount,total,
    total_cost,profit,payment_method,cash_amount,card_amount,bank_amount,credit_amount,
    payment_status,order_status,status,stock_deducted,accounted,note)
  values(v_number,'Dükkan',v_contact_id,v_contact_name,v_contact_phone,v_sub,v_discount,v_total,
    v_cost,v_total-v_cost,v_method,v_cash,v_card,v_bank,v_credit,
    case when v_credit>0 then 'Veresiye' else 'Ödendi' end,
    'Tamamlandı','completed',true,true,coalesce(p_payload->>'note',''))
  returning id into v_sale_id;

  for v_item in select value from jsonb_array_elements(p_payload->'items') e(value) loop
    v_qty:=(v_item->>'qty')::integer;
    select * into v_prod from public.products p where p.id=(v_item->>'id')::uuid;
    insert into public.sale_items(sale_id,product_id,product_name,variant,qty,quantity,unit_price,unit_cost,vat_rate,total)
    values(v_sale_id,v_prod.id,v_prod.name,'',v_qty,v_qty,v_prod.price,coalesce(v_prod.cost,0),coalesce(v_prod.vat,20),v_prod.price*v_qty);
    update public.products set stock=stock-v_qty where id=v_prod.id;
  end loop;

  if v_cash>0 then insert into public.ledger_entries(type,channel,title,amount)
    values('Gelir','Nakit','Dükkan ('||v_number||') - Nakit',v_cash); end if;
  if v_card+v_bank>0 then insert into public.ledger_entries(type,channel,title,amount)
    values('Gelir','Banka / POS','Dükkan ('||v_number||') - Kart/Havale',v_card+v_bank); end if;
  if v_credit>0 then update public.contacts set balance=coalesce(balance,0)+v_credit where id=v_contact_id; end if;
  return jsonb_build_object('id',v_sale_id,'sale_number',v_number,'total',v_total);
end;
$$;

-- 4b) Atomic web-order approval and refund. Both lock the sale row and commit all
-- stock/accounting changes together, preventing partial approvals and double refunds.
create or replace function public.approve_web_order(p_sale_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare
  v_sale public.sales%rowtype;
  v_item record;
  v_channel text;
begin
  if not public.is_admin() then raise exception 'Yetkisiz'; end if;
  select * into v_sale from public.sales where id=p_sale_id for update;
  if not found then raise exception 'Sipariş bulunamadı.'; end if;
  if v_sale.channel<>'İnternet' then raise exception 'Bu işlem yalnızca internet siparişleri içindir.'; end if;
  if v_sale.accounted or v_sale.stock_deducted then raise exception 'Sipariş daha önce onaylanmış.'; end if;
  if coalesce(v_sale.order_status,'') in ('İade / İptal','İptal','İade') then raise exception 'İptal edilmiş sipariş onaylanamaz.'; end if;

  for v_item in
    select si.product_id,si.qty,si.product_name
    from public.sale_items si where si.sale_id=v_sale.id
    order by si.product_id
  loop
    update public.products p set stock=p.stock-v_item.qty
      where p.id=v_item.product_id and coalesce(p.stock,0)>=v_item.qty;
    if not found then
      raise exception 'Stok yetersiz: %',coalesce(v_item.product_name,'Ürün');
    end if;
  end loop;

  v_channel:=case when v_sale.payment_method='Kapıda Nakit' then 'Nakit' else 'Banka / POS' end;
  insert into public.ledger_entries(type,channel,title,amount)
    values('Gelir',v_channel,'İnternet ('||coalesce(v_sale.sale_number,v_sale.id::text)||')',v_sale.total);
  update public.sales set stock_deducted=true,accounted=true,payment_status='Ödendi',
    cash_amount=case when payment_method='Kapıda Nakit' then total else 0 end,
    card_amount=0,
    bank_amount=case when payment_method='Kapıda Nakit' then 0 else total end,
    credit_amount=0,
    order_status=case when coalesce(order_status,'') in ('','Bekliyor') then 'Hazırlanıyor' else order_status end,
    status='completed'
    where id=v_sale.id;
  return jsonb_build_object('success',true,'sale_number',v_sale.sale_number);
end;
$$;

create or replace function public.refund_sale(p_sale_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare
  v_sale public.sales%rowtype;
  v_item record;
  v_channel text;
begin
  if not public.is_admin() then raise exception 'Yetkisiz'; end if;
  select * into v_sale from public.sales where id=p_sale_id for update;
  if not found then raise exception 'Satış bulunamadı.'; end if;
  if not v_sale.accounted then raise exception 'Bu satış daha önce iade edilmiş veya muhasebeleştirilmemiş.'; end if;

  if v_sale.stock_deducted then
    for v_item in
      select si.product_id,si.qty from public.sale_items si
      where si.sale_id=v_sale.id order by si.product_id
    loop
      update public.products set stock=coalesce(stock,0)+v_item.qty where id=v_item.product_id;
      if not found then raise exception 'İade edilecek ürün bulunamadı.'; end if;
    end loop;
  end if;

  if coalesce(v_sale.cash_amount,0)+coalesce(v_sale.card_amount,0)+
     coalesce(v_sale.bank_amount,0)+coalesce(v_sale.credit_amount,0)=0 then
    -- Backward-compatible fallback for any older sale without split amounts.
    v_channel:=case when v_sale.payment_method in ('Nakit','Kapıda Nakit') then 'Nakit' else 'Banka / POS' end;
    insert into public.ledger_entries(type,channel,title,amount)
      values('İade',v_channel,'İade ('||coalesce(v_sale.sale_number,v_sale.id::text)||')',v_sale.total);
  else
    if coalesce(v_sale.cash_amount,0)>0 then
      insert into public.ledger_entries(type,channel,title,amount)
        values('İade','Nakit','İade ('||coalesce(v_sale.sale_number,v_sale.id::text)||') - Nakit',v_sale.cash_amount);
    end if;
    if coalesce(v_sale.card_amount,0)+coalesce(v_sale.bank_amount,0)>0 then
      insert into public.ledger_entries(type,channel,title,amount)
        values('İade','Banka / POS','İade ('||coalesce(v_sale.sale_number,v_sale.id::text)||') - Kart/Havale',
          coalesce(v_sale.card_amount,0)+coalesce(v_sale.bank_amount,0));
    end if;
    if coalesce(v_sale.credit_amount,0)>0 then
      update public.contacts set balance=balance-v_sale.credit_amount where id=v_sale.contact_id;
      insert into public.ledger_entries(type,channel,title,amount)
        values('İade','Veresiye','İade ('||coalesce(v_sale.sale_number,v_sale.id::text)||') - Veresiye',v_sale.credit_amount);
    end if;
  end if;
  update public.sales set order_status='İade / İptal',stock_deducted=false,accounted=false,
    payment_status='İade',status='refunded'
    where id=v_sale.id;
  return jsonb_build_object('success',true,'sale_number',v_sale.sale_number);
end;
$$;

-- 4c) Atomic stock receipt: inventory and its payment/supplier balance stay in sync.
create or replace function public.receive_stock(
  p_product_id uuid,
  p_quantity integer,
  p_unit_cost numeric default null,
  p_payment_method text default 'Nakit',
  p_supplier_id bigint default null
)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare
  v_product public.products%rowtype;
  v_amount numeric;
begin
  if not public.is_admin() then raise exception 'Yetkisiz'; end if;
  if p_quantity is null or p_quantity<1 or p_quantity>100000 then
    raise exception 'Geçersiz stok miktarı.';
  end if;
  if p_unit_cost is not null and p_unit_cost<0 then raise exception 'Birim maliyet negatif olamaz.'; end if;
  if p_payment_method not in ('Nakit','Banka / POS','Tedarikçi Borcu','Kayıtsız') then
    raise exception 'Geçersiz ödeme yöntemi.';
  end if;
  select * into v_product from public.products where id=p_product_id for update;
  if not found then raise exception 'Ürün bulunamadı.'; end if;
  v_amount:=p_quantity*coalesce(nullif(p_unit_cost,0),v_product.cost,0);

  if p_payment_method='Tedarikçi Borcu' then
    if p_supplier_id is null then raise exception 'Tedarikçi seçin.'; end if;
    perform 1 from public.contacts where id=p_supplier_id and type='Tedarikçi' for update;
    if not found then raise exception 'Tedarikçi kaydı bulunamadı.'; end if;
    update public.contacts set balance=coalesce(balance,0)+v_amount where id=p_supplier_id;
  elsif p_payment_method<>'Kayıtsız' then
    insert into public.ledger_entries(type,channel,title,amount)
      values('Stok Alımı',p_payment_method,'Stok Alımı: '||v_product.name,v_amount);
  end if;

  update public.products set stock=coalesce(stock,0)+p_quantity,
    cost=coalesce(nullif(p_unit_cost,0),cost)
    where id=p_product_id;
  return jsonb_build_object('success',true,'product_id',p_product_id,
    'stock',coalesce(v_product.stock,0)+p_quantity,'amount',v_amount);
end;
$$;

-- 5) RLS and explicit Data API grants. Policies are recreated idempotently by name.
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
alter table public.urunler enable row level security;
alter table public.ayarlar enable row level security;
alter table public.muhasebe enable row level security;
alter table public.musteriler enable row level security;
alter table public.siparisler enable row level security;
alter table public.stok_hareketleri enable row level security;
alter table public.tedarikciler enable row level security;
alter table public.hives enable row level security;
alter table public.hive_logs enable row level security;

-- Remove broad default grants first, then grant only what each client needs.
revoke all on table public.categories,public.products,public.settings,public.coupons,
  public.contacts,public.sales,public.sale_items,public.ledger_entries,public.stock_movements,
  public.expenses,public.suppliers,public.warehouses,public.customers,public.profiles,
  public.admin_users,public.urunler,public.ayarlar,public.muhasebe,public.musteriler,
  public.siparisler,public.stok_hareketleri,public.tedarikciler,public.hives,public.hive_logs
  from public,anon,authenticated;
revoke all on public.store_products from public,anon,authenticated;

grant select on public.categories,public.settings to anon,authenticated;
grant select on public.products to authenticated;
-- Public catalogue gets display columns only; internal cost and purchase_price stay private.
grant select(id,sku,name,category,old_price,price,vat,stock,min_stock,desi,bulk,variants,description,image_url,active)
  on public.products to anon;
grant select,insert,update,delete on public.categories,public.products,public.settings,
  public.coupons,public.contacts,public.sales,public.sale_items,public.ledger_entries,
  public.stock_movements,public.expenses,public.suppliers,public.warehouses,
  public.customers,public.profiles,public.urunler to authenticated;
grant select on public.admin_users to authenticated;
grant select,insert,update,delete on public.hives,public.hive_logs to authenticated;

drop policy if exists "Public can read categories" on public.categories;
drop policy if exists "Admins manage categories" on public.categories;
create policy "Public can read categories" on public.categories for select to anon,authenticated using(true);
create policy "Admins manage categories" on public.categories for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));

drop policy if exists "Public can read active products" on public.products;
drop policy if exists "Admins manage products" on public.products;
create policy "Public can read active products" on public.products for select to anon,authenticated using(active=true);
create policy "Admins manage products" on public.products for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));

drop policy if exists "Public can read storefront settings" on public.settings;
drop policy if exists "Admins manage settings" on public.settings;
create policy "Public can read storefront settings" on public.settings for select to anon,authenticated using(true);
create policy "Admins manage settings" on public.settings for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));

drop policy if exists "Admins manage coupons" on public.coupons;
create policy "Admins manage coupons" on public.coupons for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage contacts" on public.contacts;
create policy "Admins manage contacts" on public.contacts for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage sales" on public.sales;
create policy "Admins manage sales" on public.sales for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage sale items" on public.sale_items;
create policy "Admins manage sale items" on public.sale_items for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage ledger" on public.ledger_entries;
create policy "Admins manage ledger" on public.ledger_entries for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));

drop policy if exists "Admins manage stock movements" on public.stock_movements;
create policy "Admins manage stock movements" on public.stock_movements for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage expenses" on public.expenses;
create policy "Admins manage expenses" on public.expenses for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage suppliers" on public.suppliers;
create policy "Admins manage suppliers" on public.suppliers for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage warehouses" on public.warehouses;
create policy "Admins manage warehouses" on public.warehouses for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage customers" on public.customers;
create policy "Admins manage customers" on public.customers for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage profiles" on public.profiles;
create policy "Admins manage profiles" on public.profiles for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins read admin users" on public.admin_users;
create policy "Admins read admin users" on public.admin_users for select to authenticated
  using((select public.is_admin()));
drop policy if exists "Admins manage legacy urunler" on public.urunler;
create policy "Admins manage legacy urunler" on public.urunler for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage legacy ayarlar" on public.ayarlar;
create policy "Admins manage legacy ayarlar" on public.ayarlar for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage legacy muhasebe" on public.muhasebe;
create policy "Admins manage legacy muhasebe" on public.muhasebe for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage legacy musteriler" on public.musteriler;
create policy "Admins manage legacy musteriler" on public.musteriler for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage legacy siparisler" on public.siparisler;
create policy "Admins manage legacy siparisler" on public.siparisler for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage legacy stok hareketleri" on public.stok_hareketleri;
create policy "Admins manage legacy stok hareketleri" on public.stok_hareketleri for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));
drop policy if exists "Admins manage legacy tedarikciler" on public.tedarikciler;
create policy "Admins manage legacy tedarikciler" on public.tedarikciler for all to authenticated
  using((select public.is_admin())) with check((select public.is_admin()));

drop policy if exists "Owners manage hives" on public.hives;
create policy "Owners manage hives" on public.hives for all to authenticated
  using((select auth.uid())=owner_id) with check((select auth.uid())=owner_id);
drop policy if exists "Owners manage hive logs" on public.hive_logs;
create policy "Owners manage hive logs" on public.hive_logs for all to authenticated
  using((select auth.uid())=owner_id) with check((select auth.uid())=owner_id);

-- The catalogue view must obey the caller's RLS policies.
alter view public.store_products set (security_invoker=true);
grant select on public.store_products to anon,authenticated;

-- This bucket currently has zero objects. Public read is required by getPublicUrl;
-- writes remain admin-only. Recheck object count before applying in production.
update storage.buckets set public=true where id='product-images';
drop policy if exists product_images_access on storage.objects;
drop policy if exists "Public can view product images" on storage.objects;
drop policy if exists "Admins manage product images" on storage.objects;
create policy "Public can view product images" on storage.objects
  for select to anon,authenticated using(bucket_id='product-images');
create policy "Admins manage product images" on storage.objects
  for all to authenticated using(bucket_id='product-images' and (select public.is_admin()))
  with check(bucket_id='product-images' and (select public.is_admin()));

-- Privileged functions are not directly callable by anonymous users.
revoke all on function public.is_admin() from public,anon;
revoke all on function public.is_arici_deposu_admin() from public,anon;
revoke all on function public.get_demand_forecast() from public,anon;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_arici_deposu_admin() to authenticated;
grant execute on function public.get_demand_forecast() to authenticated;
revoke all on function public.receive_stock(uuid,integer,numeric,text,bigint) from public,anon;
grant execute on function public.receive_stock(uuid,integer,numeric,text,bigint) to authenticated;
revoke all on function public.approve_web_order(uuid) from public,anon;
grant execute on function public.approve_web_order(uuid) to authenticated;
revoke all on function public.refund_sale(uuid) from public,anon;
grant execute on function public.refund_sale(uuid) to authenticated;
revoke all on function public.complete_pos_sale(jsonb) from public,anon;
grant execute on function public.complete_pos_sale(jsonb) to authenticated;
revoke all on function public.check_coupon(text) from public;
grant execute on function public.check_coupon(text) to anon,authenticated;
revoke all on function public.place_web_order(jsonb) from public;
grant execute on function public.place_web_order(jsonb) to anon,authenticated;
revoke all on function public.track_order(text,text) from public;
grant execute on function public.track_order(text,text) to anon,authenticated;

notify pgrst, 'reload schema';

commit;
