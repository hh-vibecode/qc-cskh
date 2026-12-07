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
  return format('kích kéo bù %s → %s (token vault cập nhật %s)', v_tu, v_den, v_vault);
end $$;
revoke execute on function public.qc_tu_keo_khi_token_moi() from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'qc-canh-token';
select cron.schedule('qc-canh-token', '15,35,45,55 * * * *', $$select public.qc_tu_keo_khi_token_moi()$$);
