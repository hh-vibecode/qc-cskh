-- Cảnh báo lỗi bật popup trên app QC (anh Hải 5/12/2026: "lỗi thì báo popup thẳng lên app").
-- 2–5/12 token Pancake hỏng 4 ngày, job chỉ gửi 1 mail rồi im (luật 28/11) và app không hiện gì → anh không biết.
-- qc_canh_bao(p_ma) trả danh sách lỗi ĐANG MỞ (rỗng = ổn). App gọi lúc mở trang + 10 phút / lần, có lỗi là bật popup.
--   1. Mỗi loại lượt chạy (keo-gio / keo-quet / keo-tay / cham / tai-lieu): lượt MỚI NHẤT là "loi" → báo, kèm lỗi từ lúc nào.
--   2. Kéo tin: > 90 phút không có lượt nào (job chết / GitHub tắt lịch).
--   3. Chấm cloud: 8h–24h VN mà > 3 giờ không có lượt chấm nào (lịch hết lượt / dừng).
--   4. Kênh đang dùng bị đỏ — bỏ qua khi kéo tin đang lỗi (cùng một gốc, vd token hỏng làm đỏ hết).
-- Monsieur Claude
create or replace function public.qc_canh_bao(p_ma text)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'extensions'
set statement_timeout to '5s'
as $function$
declare
  kq jsonb := '[]'::jsonb;
  r record;
  keo_loi boolean := false;
  t_keo timestamptz;
  t_cham timestamptz;
  gio_vn int := extract(hour from now() at time zone 'Asia/Ho_Chi_Minh');
  ten_loai jsonb := '{"keo-gio":"Kéo tin mỗi giờ","keo-quet":"Quét lớn","keo-tay":"Kéo tay","cham":"Chấm (cloud)","tai-lieu":"Kiểm tài liệu quy trình"}';
begin
  perform qc_chan(p_ma);

  -- 1. lượt mới nhất của từng loại đang lỗi
  for r in
    select distinct on (x.loai) x.loai, x.bat_dau, x.loi
    from qc_nhat_ky_chay x
    where x.bat_dau >= now() - interval '14 days'
    order by x.loai, x.bat_dau desc
  loop
    continue when r.loai is null;
    if exists (select 1 from qc_nhat_ky_chay y where y.loai = r.loai and y.bat_dau = r.bat_dau and y.trang_thai = 'loi') then
      if r.loai like 'keo%' then keo_loi := true; end if;
      kq := kq || jsonb_build_object(
        'ma', 'chay:' || r.loai,
        'tieu_de', coalesce(ten_loai ->> r.loai, r.loai) || ' đang lỗi',
        'chi_tiet', coalesce(nullif(r.loi, ''), 'Không ghi lý do'),
        -- lỗi liên tục từ lượt lỗi đầu tiên sau lượt thành công cuối
        'tu_luc', (select min(z.bat_dau) from qc_nhat_ky_chay z
                   where z.loai = r.loai and z.trang_thai = 'loi'
                     and z.bat_dau > coalesce((select max(w.bat_dau) from qc_nhat_ky_chay w
                                               where w.loai = r.loai and w.trang_thai = 'thanh_cong'), '-infinity')),
        'ok_cuoi', (select max(w.bat_dau) from qc_nhat_ky_chay w where w.loai = r.loai and w.trang_thai = 'thanh_cong'));
    end if;
  end loop;

  -- 2. kéo tin không chạy
  select max(bat_dau) into t_keo from qc_nhat_ky_chay where loai like 'keo%';
  if t_keo is null or now() - t_keo > interval '90 minutes' then
    kq := kq || jsonb_build_object('ma', 'keo:khong-chay', 'tieu_de', 'Không có lượt kéo tin nào',
      'chi_tiet', 'Job kéo tin (GitHub, mỗi giờ phút 25) không chạy hơn 90 phút — tin khách mới không về app.',
      'tu_luc', t_keo);
  end if;

  -- 3. chấm cloud không chạy (chỉ trong giờ có lịch 8h–24h VN)
  select max(bat_dau) into t_cham from qc_nhat_ky_chay where loai = 'cham';
  if gio_vn >= 8 and (t_cham is null or now() - t_cham > interval '3 hours') then
    kq := kq || jsonb_build_object('ma', 'cham:khong-chay', 'tieu_de', 'Lịch chấm cloud không chạy',
      'chi_tiet', 'Hơn 3 giờ không có lượt chấm nào (cả 3 lịch chính / dự phòng / bổ sung) — tài khoản Claude có thể hết lượt.',
      'tu_luc', t_cham);
  end if;

  -- 4. kênh đỏ (khi kéo tin không lỗi)
  if not keo_loi and exists (select 1 from qc_kenh where kich_hoat and trang_thai = 'loi') then
    kq := kq || jsonb_build_object('ma', 'kenh:' || (select string_agg(page_id, ',' order by page_id) from qc_kenh where kich_hoat and trang_thai = 'loi'),
      'tieu_de', 'Kênh kết nối bị lỗi',
      'chi_tiet', (select string_agg(ten || ' (' || kenh || '): ' || coalesce(ly_do, ''), E'\n' order by kenh, ten)
                   from qc_kenh where kich_hoat and trang_thai = 'loi'),
      'tu_luc', (select min(lan_ok) from qc_kenh where kich_hoat and trang_thai = 'loi'));
  end if;

  return kq;
end $function$;

revoke all on function public.qc_canh_bao(text) from public;
grant execute on function public.qc_canh_bao(text) to anon, authenticated;
