-- TỰ KÉO LẠI KHI TOKEN PANCAKE ĐƯỢC THAY (anh Hải 07/12/2026: "set luồng auto kéo token trên supabase về khi thấy token chết").
-- Job kéo tin vốn đã lấy token từ vault MKT 'pancake_session_token' MỖI lượt (tools/lay-token-vault.js). Chỗ thiếu: token chết
-- → dấu qc_cau_hinh 'pancake_token_hong'; MKT thay token mới vào vault rồi QC vẫn phải chờ tới lượt :25 kế tiếp, và lượt mốc
-- chỉ quét tối đa 60 trang / page nên khoảng chết phải kéo bù tay (05/12 phải kéo bù 02–05/12 bằng tay).
-- Nay: pg_cron 'qc-canh-token' phút 15/35/45/55 (tránh phút 0–10 của MKT và lượt :25) gọi qc_tu_keo_khi_token_moi():
--   còn dấu token hỏng + vault được cập nhật SAU lúc hỏng + chưa kích cho bản vault này → kích job kéo KHOẢNG NGÀY
--   từ ngày của mốc kéo cuối (trước lúc hỏng) tới hôm nay. Job thấy token chạy → xoá dấu, kéo bù, dời mốc (keo-tin.js).
--   Ghi 'token_vault_da_keo' = updated_at của vault để không kích lặp nếu token mới cũng chết.
-- Chỉ ĐỌC updated_at của vault.secrets (không đọc giá trị token). Không có dấu hỏng → không làm gì (chỉ 1 truy vấn nhỏ).
-- Monsieur Claude
create or replace function public.qc_tu_keo_khi_token_moi() returns text
language plpgsql security definer set search_path = public, extensions set statement_timeout = '5s' as $$
declare
  v_hong timestamptz; v_vault timestamptz; v_da text; v_moc timestamptz; v_tu date; v_den date;
begin
  select gia_tri::timestamptz into v_hong from qc_cau_hinh where khoa = 'pancake_token_hong';
  if v_hong is null then return 'token đang tốt'; end if;
  select updated_at into v_vault from vault.secrets where name = 'pancake_session_token';
  if v_vault is null or v_vault <= v_hong then return 'chờ token mới trong vault MKT'; end if;
  select gia_tri into v_da from qc_cau_hinh where khoa = 'token_vault_da_keo';
  if v_da = v_vault::text then return 'đã kích kéo bù cho bản token này'; end if;
  select gia_tri::timestamptz into v_moc from qc_cau_hinh where khoa = 'moc_keo:sale_response_review';
  v_tu  := (least(coalesce(v_moc, v_hong), v_hong) at time zone 'Asia/Ho_Chi_Minh')::date;
  v_den := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  perform public.qc_keo_tin(v_tu, v_den);
  insert into qc_cau_hinh (khoa, gia_tri) values ('token_vault_da_keo', v_vault::text)
    on conflict (khoa) do update set gia_tri = excluded.gia_tri;
  -- 07/12: đánh dấu các ngày kéo bù (trừ hôm nay) để lô tiềm năng đánh giá bù — xem qc_lo_tiem_nang bên dưới
  insert into qc_cau_hinh (khoa, gia_tri, cap_nhat)
    select 'tn_ngay_bu', string_agg(g::date::text, ',' order by g), now() from generate_series(v_tu, v_den - 1, interval '1 day') g
    having count(*) > 0
    on conflict (khoa) do update set gia_tri = excluded.gia_tri, cap_nhat = now();
  return format('kích kéo bù %s → %s (token vault cập nhật %s)', v_tu, v_den, v_vault);
end $$;
revoke execute on function public.qc_tu_keo_khi_token_moi() from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'qc-canh-token';
select cron.schedule('qc-canh-token', '15,35,45,55 * * * *', $$select public.qc_tu_keo_khi_token_moi()$$);

-- ── 07/12: NGÀY KÉO BÙ CŨNG PHẢI ĐƯỢC ĐÁNH GIÁ TIỀM NĂNG ──────────────────────────────────────────────────────────────
-- Đợt token chết 02–06/12: dữ liệu được kéo bù về sau, nhưng lô tiềm năng chỉ lấy HÔM NAY (lượt trước 9h thêm hôm qua) → ngày 02, 03,
-- 04, 06/12 không có lượt đánh giá nào, khách các ngày đó không lên app MKT (phát hiện 07/12, đã bù tay 169 hội thoại).
-- Nay: qc_tu_keo_khi_token_moi ghi danh sách ngày kéo bù vào qc_cau_hinh 'tn_ngay_bu'; qc_lo_tiem_nang (gọi không p_ngay) phục vụ
-- các ngày đó TRƯỚC (cũ → mới), ngày nào hết dòng VÀ mốc kéo đã qua lúc đánh dấu (lượt kéo bù đã chạy xong) thì gỡ khỏi danh sách.
-- Thân lô 1 ngày giữ nguyên bản đang chạy, chỉ tách ra hàm nội bộ qc_lo_tiem_nang_mot_ngay (không cấp cho anon).
CREATE OR REPLACE FUNCTION public.qc_lo_tiem_nang_mot_ngay(d date, p_so integer DEFAULT 40)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
 SET statement_timeout TO '20s'
AS $function$
begin
  return coalesce((select jsonb_agg(to_jsonb(x)) from (
    select s.id, s.page_name, s.customer_name, s.sale_name, d as ngay,
           not qc_la_inbox(s.conv_id, s.page_id) la_binh_luan,
           qc_page_si(s.page_name) page_si,                                   -- 23/11: true → phải xếp loai_khach
           right(s.full_thread, 6000) thread
    from sale_response_review s
    left join qc_khach_tiem_nang k on k.ngay = d and k.review_id = s.id
    where s.verdict <> 'khong_lien_quan' and not coalesce(s.noi_bo, false) and s.conv_id not like 'pzl\_%'   -- chỉ Social (20/11)
      and s.conv_date >= d - 1
      and s.full_thread ~ ('\[' || d::text || ' \d\d:\d\d\] Khách:')
      and qc_co_bao_gia(s.full_thread)
      and not (s.khach_id is not null and not qc_la_inbox(s.conv_id, s.page_id)
               and exists (select 1 from sale_response_review i where i.page_id = s.page_id and i.khach_id = s.khach_id and i.id <> s.id
                             and qc_la_inbox(i.conv_id, i.page_id) and i.verdict <> 'khong_lien_quan' and i.conv_date >= d - 1
                             and i.full_thread ~ ('\[' || d::text || ' \d\d:\d\d\] Khách:') and qc_co_bao_gia(i.full_thread)))
      and (k.review_id is null
           or (regexp_match(right(s.full_thread, 300), '\[(\d{4}-\d\d-\d\d \d\d:\d\d)\][^\n]*$'))[1]::timestamp
              > (k.danh_gia_luc at time zone 'Asia/Ho_Chi_Minh'))
    order by s.id
    limit least(greatest(p_so, 1), 60)) x), '[]'::jsonb);
end $function$;
revoke execute on function public.qc_lo_tiem_nang_mot_ngay(date, integer) from public, anon, authenticated;

create or replace function public.qc_lo_tiem_nang(p_ma text, p_ngay date default null::date, p_so integer default 40)
 returns jsonb language plpgsql security definer set search_path to 'public', 'extensions' set statement_timeout to '20s'
as $function$
declare v_ds text; v_luc timestamptz; v_moc timestamptz; dd date; r jsonb; v_con text[] := '{}';
begin
  perform qc_chan_cham(p_ma);
  if p_ngay is not null then return qc_lo_tiem_nang_mot_ngay(p_ngay, p_so); end if;
  select gia_tri, cap_nhat into v_ds, v_luc from qc_cau_hinh where khoa = 'tn_ngay_bu';
  if coalesce(v_ds, '') <> '' then
    select gia_tri::timestamptz into v_moc from qc_cau_hinh where khoa = 'moc_keo:sale_response_review';
    for dd in select x::date from unnest(string_to_array(v_ds, ',')) x order by 1 loop
      if r is null or r = '[]'::jsonb then
        r := qc_lo_tiem_nang_mot_ngay(dd, p_so);
        if r <> '[]'::jsonb or v_moc is null or v_moc <= v_luc then v_con := v_con || dd::text; end if;   -- còn việc / kéo bù chưa xong → giữ
      else v_con := v_con || dd::text; end if;
    end loop;
    if array_to_string(v_con, ',') <> v_ds then
      update qc_cau_hinh set gia_tri = array_to_string(v_con, ',') where khoa = 'tn_ngay_bu';   -- không đổi cap_nhat (giữ lúc đánh dấu)
    end if;
    if r <> '[]'::jsonb then return r; end if;
  end if;
  return qc_lo_tiem_nang_mot_ngay((now() at time zone 'Asia/Ho_Chi_Minh')::date, p_so);
end $function$;
