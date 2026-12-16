\set ON_ERROR_STOP on

-- Seed only the isolated CI database.
insert into public.admin_users(user_id) values('11111111-1111-4111-8111-111111111111');
insert into public.categories(id,name) values('22222222-2222-4222-8222-222222222222','Arı Yemleri');
insert into public.settings(key,value) values
  ('shipBase','65'),('shipPerDesi','8'),('freeShipping','2500'),('maxSubPct','35');
insert into public.coupons(code,type,value,min_order,active) values('ARICI10','percent',10,500,true);
insert into public.products(
  id,name,sku,category,price,cost,vat,stock,desi,bulk,variants,active
) values(
  '33333333-3333-4333-8333-333333333333','Test Arı Keki','TEST-001','Arı Yemleri',
  1000,500,20,100,2,true,'["Mavi","Kırmızı"]'::jsonb,true
);
insert into public.contacts(type,name,phone,balance) values
  ('Müşteri','Test Müşteri','05551234567',0),
  ('Tedarikçi','Test Tedarikçi','05550000000',0);
insert into public.hives(owner_id,apiary_name,allow_demand_stats)
values('11111111-1111-4111-8111-111111111111','CI Arılığı',true);
insert into public.hive_logs(hive_id,owner_id,action_type,material_name,quantity,unit)
select id,owner_id,'Besleme','Şurup',2,'litre' from public.hives limit 1;

-- Anonymous storefront access: catalogue view works, sensitive product cost is denied.
set role anon;
select count(*) from public.store_products;
do $$
begin
  begin
    perform cost from public.products limit 1;
    raise exception 'Anon role unexpectedly read product cost.';
  exception when insufficient_privilege then
    null;
  end;
end $$;
select public.check_coupon('ARICI10')->>'code';
select (public.place_web_order(jsonb_build_object(
  'items',jsonb_build_array(
    jsonb_build_object('id','33333333-3333-4333-8333-333333333333','qty',1,'variant','Mavi'),
    jsonb_build_object('id','33333333-3333-4333-8333-333333333333','qty',2,'variant','Kırmızı')
  ),
  'customerName','CI Alıcı','customerPhone','05551234567',
  'customerAddress','Test adresi, İstanbul','deliveryType','standard',
  'paymentMethod','Havale / EFT','couponCode','ARICI10','note','CI test'
)))->>'sale_number' as web_order_code \gset
select public.track_order(:'web_order_code','05551234567')->>'sale_number';

-- The anonymous customer cannot call the admin predicate.
do $$
begin
  begin
    perform public.is_admin();
    raise exception 'Anon role unexpectedly executed is_admin.';
  exception when insufficient_privilege then
    null;
  end;
end $$;
reset role;

-- Admin approval and refund are atomic and restore stock.
select id::text as web_sale_id from public.sales where sale_number=:'web_order_code' \gset
set request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
set role authenticated;
select public.is_admin();
select public.approve_web_order(:'web_sale_id'::uuid);
select public.refund_sale(:'web_sale_id'::uuid);

-- Atomic stock receiving, both cash and supplier credit.
select id::text as supplier_id from public.contacts where name='Test Tedarikçi' \gset
select public.receive_stock(
  '33333333-3333-4333-8333-333333333333',5,600,'Nakit',null
);
select public.receive_stock(
  '33333333-3333-4333-8333-333333333333',2,600,'Tedarikçi Borcu',:'supplier_id'::bigint
);
-- "Sadece Stok" is intentionally not entered into the cash ledger.
select public.receive_stock(
  '33333333-3333-4333-8333-333333333333',3,600,'Kayıtsız',null
);

-- POS cash sale and refund.
do $$
declare r jsonb;
begin
  r:=public.complete_pos_sale(jsonb_build_object(
    'items',jsonb_build_array(jsonb_build_object('id','33333333-3333-4333-8333-333333333333','qty',2)),
    'paymentMethod','Nakit','discount',100,'cash',1900,'card',0,'bank',0,'credit',0,'note','CI POS'
  ));
  perform public.refund_sale((r->>'id')::uuid);
end $$;

-- POS credit sale: customer balance is increased, then reversed on refund.
do $$
declare r jsonb; cid bigint; bal numeric;
begin
  select id into cid from public.contacts where name='Test Müşteri';
  r:=public.complete_pos_sale(jsonb_build_object(
    'items',jsonb_build_array(jsonb_build_object('id','33333333-3333-4333-8333-333333333333','qty',1)),
    'contactId',cid,'paymentMethod','Veresiye','discount',0,
    'cash',0,'card',0,'bank',0,'credit',1000,'note','CI veresiye'
  ));
  select balance into bal from public.contacts where id=cid;
  if bal<>1000 then raise exception 'Customer balance was not increased.'; end if;
  perform public.refund_sale((r->>'id')::uuid);
  select balance into bal from public.contacts where id=cid;
  if bal<>0 then raise exception 'Customer balance was not reversed on refund.'; end if;
end $$;

-- POS split tender: cash, card, bank and credit components are all reversed correctly.
do $$
declare r jsonb; cid bigint; bal numeric;
begin
  select id into cid from public.contacts where name='Test Müşteri';
  r:=public.complete_pos_sale(jsonb_build_object(
    'items',jsonb_build_array(jsonb_build_object('id','33333333-3333-4333-8333-333333333333','qty',1)),
    'contactId',cid,'paymentMethod','Parçalı','discount',0,
    'cash',400,'card',300,'bank',200,'credit',100,'note','CI split'
  ));
  select balance into bal from public.contacts where id=cid;
  if bal<>100 then raise exception 'Split-payment credit was not added.'; end if;
  perform public.refund_sale((r->>'id')::uuid);
  select balance into bal from public.contacts where id=cid;
  if bal<>0 then raise exception 'Split-payment credit was not reversed.'; end if;
end $$;

-- Demand forecast is admin-only and returns the seeded hive activity.
select count(*) from public.get_demand_forecast();

-- Final assertions.
do $$
declare v_stock integer; v_supplier_balance numeric;
begin
  select stock into v_stock from public.products where id='33333333-3333-4333-8333-333333333333';
  if v_stock<>110 then raise exception 'Unexpected final stock: %',v_stock; end if;
  select balance into v_supplier_balance from public.contacts where name='Test Tedarikçi';
  if v_supplier_balance<>1200 then raise exception 'Unexpected supplier balance: %',v_supplier_balance; end if;
end $$;
