-- TÓM TẮT TRAO ĐỔI cho khách tiềm năng (07/12/2026 — phiên MKT nhờ theo yêu cầu anh Hải: "nhờ qc tổng hợp luôn nội dung trao đổi
-- với các khách hàng tiềm năng và gắn luôn vào lượt chăm sóc đầu tiên của khách đấy khi push lên app, thay vì để tin nhắn dài dòng").
-- Cột tom_tat (text, ≤ 240 ký tự) ở qc_khach_tiem_nang — AI ghi cùng lượt ra ly_do; view qc_khach_tiem_nang_ngay thêm cột CUỐI tom_tat.
-- App MKT đọc tom_tat làm nội dung lượt chăm sóc đầu tiên (salesi_crm, MKT tự ghi). Chỉ THÊM — không đổi / xoá cột cũ.
-- Monsieur Claude
alter table public.qc_khach_tiem_nang add column if not exists tom_tat text;
alter table public.qc_khach_tiem_nang_trung_bo add column if not exists tom_tat text;

-- Ghi: tom_tat KHÔNG bắt buộc (thiếu thì giữ tóm tắt cũ của dòng — để lô không bị từ chối cả lô), dài > 240 ký tự thì từ chối.
create or replace function public.qc_ghi_tiem_nang(p_ma text, p_ngay date, p_rows jsonb)
 returns jsonb language plpgsql security definer set search_path to 'public', 'extensions' set statement_timeout to '20s'
as $function$
declare r jsonb; loi text[] := '{}'; n int; d date := coalesce(p_ngay, (now() at time zone 'Asia/Ho_Chi_Minh')::date); gop int;
begin
  perform qc_chan_cham(p_ma);
  if jsonb_typeof(p_rows) <> 'array' then raise exception 'p_rows phải là mảng'; end if;
  for r in select * from jsonb_array_elements(p_rows) loop
    if coalesce(r->>'ket','') not in ('tiem_nang','da_chot','tu_choi','chua_du') then
      loi := loi || format('#%s: ket "%s" không hợp lệ', r->>'id', r->>'ket');
    elsif coalesce(trim(r->>'ly_do'),'') = '' then loi := loi || format('#%s: thiếu ly_do', r->>'id');
    elsif length(trim(coalesce(r->>'tom_tat',''))) > 240 then loi := loi || format('#%s: tom_tat dài %s ký tự (tối đa 240)', r->>'id', length(trim(r->>'tom_tat')));
    elsif r->>'loai_khach' is not null and r->>'loai_khach' not in ('si','le') then
      loi := loi || format('#%s: loai_khach "%s" không hợp lệ', r->>'id', r->>'loai_khach');
    elsif r->>'ket' in ('tiem_nang','tu_choi') and coalesce(r->>'loai_khach','') = ''   -- lọc trước (anh 23/11): chỉ tệp tiềm năng mới cần
          and exists (select 1 from sale_response_review s where s.id = (r->>'id')::bigint and qc_page_si(s.page_name)) then
      loi := loi || format('#%s: page Shidai, kết quả %s phải có loai_khach "si" hoặc "le"', r->>'id', r->>'ket');
    end if;
  end loop;
  if array_length(loi, 1) > 0 then return jsonb_build_object('ghi', 0, 'loi', to_jsonb(loi)); end if;
  insert into qc_khach_tiem_nang (ngay, review_id, ket, ly_do, danh_gia_luc, loai_khach, tom_tat)
  select d, s.id, x->>'ket', trim(x->>'ly_do'), now(),
         case when qc_page_si(s.page_name) then x->>'loai_khach' else 'le' end, nullif(trim(x->>'tom_tat'), '')
  from jsonb_array_elements(p_rows) x join sale_response_review s on s.id = (x->>'id')::bigint
  on conflict (ngay, review_id) do update set ket = excluded.ket, ly_do = excluded.ly_do, loai_khach = excluded.loai_khach,
    tom_tat = coalesce(excluded.tom_tat, qc_khach_tiem_nang.tom_tat), danh_gia_luc = now();
  get diagnostics n = row_count;
  gop := qc_gop_tiem_nang_trung(d);
  return jsonb_build_object('ghi', n, 'gui', jsonb_array_length(p_rows), 'gop_trung', gop);
end $function$;

-- (create or replace giữ nguyên quyền cũ của hàm — không cấp / thu lại)

-- Gộp trùng (20/11) mang theo tom_tat của dòng được chọn kết quả
CREATE OR REPLACE FUNCTION public.qc_gop_tiem_nang_trung(p_ngay date DEFAULT NULL::date)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
 SET statement_timeout TO '20s'
AS $function$
declare n int;
begin
  drop table if exists _tn_x;
  create temp table _tn_x as
    select k.ngay, k.review_id, k.ket, k.ly_do, k.loai_khach, k.tom_tat, s.page_id, s.khach_id,
           qc_la_inbox(s.conv_id, s.page_id) la_inbox,
           case k.ket when 'da_chot' then 1 when 'tiem_nang' then 2 when 'tu_choi' then 3 else 4 end hang,
           count(*) over (partition by k.ngay, s.page_id, s.khach_id) so
    from qc_khach_tiem_nang k join sale_response_review s on s.id = k.review_id
    where s.khach_id is not null and s.page_id is not null and (p_ngay is null or k.ngay = p_ngay);
  delete from _tn_x where so < 2;
  drop table if exists _tn_g;
  create temp table _tn_g as
    select g.ngay, g.page_id, g.khach_id, g.review_id giu, t.ket, t.tom_tat, case when t.la_inbox then t.ly_do else '(từ bình luận) ' || t.ly_do end ly_do,
           l.loai_khach
    from (select distinct on (ngay, page_id, khach_id) ngay, page_id, khach_id, review_id from _tn_x
          order by ngay, page_id, khach_id, la_inbox desc, review_id) g
    join (select distinct on (ngay, page_id, khach_id) ngay, page_id, khach_id, ket, ly_do, tom_tat, la_inbox from _tn_x
          order by ngay, page_id, khach_id, hang, la_inbox desc, review_id) t using (ngay, page_id, khach_id)
    join (select ngay, page_id, khach_id, max(loai_khach) loai_khach from _tn_x group by 1, 2, 3) l using (ngay, page_id, khach_id);
  insert into qc_khach_tiem_nang_trung_bo (ngay, review_id, ket, ly_do, danh_gia_luc, bo_luc, loai_khach, tom_tat)
    select k.ngay, k.review_id, k.ket, k.ly_do, k.danh_gia_luc, now(), k.loai_khach, k.tom_tat
    from qc_khach_tiem_nang k join _tn_x x on x.ngay = k.ngay and x.review_id = k.review_id
    join _tn_g g on g.ngay = x.ngay and g.page_id = x.page_id and g.khach_id = x.khach_id and x.review_id <> g.giu;
  delete from qc_khach_tiem_nang k using _tn_x x, _tn_g g
    where x.ngay = k.ngay and x.review_id = k.review_id and g.ngay = x.ngay and g.page_id = x.page_id and g.khach_id = x.khach_id and x.review_id <> g.giu;
  get diagnostics n = row_count;
  update qc_khach_tiem_nang k set ket = g.ket, ly_do = g.ly_do, loai_khach = coalesce(g.loai_khach, k.loai_khach), tom_tat = coalesce(g.tom_tat, k.tom_tat) from _tn_g g
    where k.ngay = g.ngay and k.review_id = g.giu
      and (k.ket, k.ly_do, k.loai_khach, k.tom_tat) is distinct from (g.ket, g.ly_do, coalesce(g.loai_khach, k.loai_khach), coalesce(g.tom_tat, k.tom_tat));
  return n;
end $function$;

-- View app MKT đọc: thêm cột CUỐI tom_tat (định nghĩa còn lại giữ nguyên bản đang chạy 07/12). Đo tốc độ bằng view tạm trước khi thay (bài học 18).
create or replace view public.qc_khach_tiem_nang_ngay as
WITH k AS (
         SELECT k.ngay,
            k.review_id,
            k.ket,
            k.ly_do,
            k.danh_gia_luc,
            k.loai_khach,
            k.tom_tat
           FROM qc_khach_tiem_nang k
          WHERE NOT (EXISTS ( SELECT 1
                   FROM qc_khach_tiem_nang k2
                  WHERE k2.review_id = k.review_id AND (k2.ngay > k.ngay OR k2.ngay = k.ngay AND k2.danh_gia_luc > k.danh_gia_luc)))
        ), x AS (
         SELECT k.ngay,
            k.ket,
            k.ly_do,
            k.danh_gia_luc,
            k.loai_khach AS k_loai_khach,
            k.tom_tat,
            s.id,
            s.conv_date,
            s.page_name,
            s.conv_id,
            s.customer_name,
            s.phone,
            s.sale_name,
            s.customer_ask,
            s.sale_reply,
            s.verdict,
            s.issue,
            s.suggestion,
            s.severity,
            s.source_faq,
            s.reviewed_at,
            s.conv_at,
            s.full_thread,
            s.pancake_url,
            s.cham_boi,
            s.page_id,
            s.sai_quy_trinh,
            s.tg_phan_hoi_tb,
            s.tg_phan_hoi_max,
            s.tg_ngoai_gio,
            s.khach_id,
            s.noi_bo,
            c.review_id AS ckt_id,
            c.ly_do AS ckt_ly_do,
            xn.tin_luc AS xn_luc,
            xn.tin_luc IS NOT NULL AND tc.m[2] = 'Sale'::text AND (tc.m[1]::timestamp without time zone AT TIME ZONE 'Asia/Ho_Chi_Minh'::text) >= xn.tin_luc AND xn.tin_luc <= (now() - '2 days'::interval) AS xn_qua_han,
            tc.m[1]::timestamp without time zone AS tin_cuoi,
            tc.m[2] AS ai_cuoi,
            bg.bao_gia_n IS NOT NULL AND COALESCE(bg.khach_n, 0::bigint) < bg.bao_gia_n AS im_sau_bao_gia,
            bg.sale_n IS NOT NULL AND COALESCE(bg.khach_n, 0::bigint) < bg.sale_n AND bg.sale_ts::timestamp without time zone < ((now() AT TIME ZONE 'Asia/Ho_Chi_Minh'::text) - '7 days'::interval) AS khach_dung,
            (now() AT TIME ZONE 'Asia/Ho_Chi_Minh'::text)::date - bg.sale_ts::timestamp without time zone::date AS ngay_im_sale,
            COALESCE(bg.khach_n, 0::bigint) > COALESCE(bg.sale_n, 0::bigint) AS khach_cho
           FROM k
             JOIN sale_response_review s ON s.id = k.review_id
             LEFT JOIN LATERAL ( SELECT c_1.review_id,
                    c_1.ly_do
                   FROM qc_chua_khai_thac c_1
                  WHERE c_1.review_id = s.id AND c_1.ket AND NOT (EXISTS ( SELECT 1
                           FROM regexp_matches("right"(s.full_thread, 3000), '\[(\d{4}-\d\d-\d\d \d\d:\d\d)\] (?!Bot:)'::text, 'g'::text) m(m)
                          WHERE (m.m[1]::timestamp without time zone AT TIME ZONE 'Asia/Ho_Chi_Minh'::text) > c_1.tin_cuoi_luc))
                  ORDER BY c_1.tin_cuoi_luc DESC
                 LIMIT 1) c ON true
             LEFT JOIN LATERAL ( SELECT regexp_match("right"(s.full_thread, 4000), '.*\[(\d{4}-\d\d-\d\d \d\d:\d\d)\] (Khách|Sale)'::text, 's'::text) AS m) tc ON true
             LEFT JOIN LATERAL ( SELECT max(t_1.n) FILTER (WHERE t_1.l ~ '^\[[^]]+\] Sale[^:]*:[^\n]*(\d+([.,]\d+)?\s*(tr\M|triệu|k\M|nghìn|ngàn)|\d{1,3}([.,]\d{3}){1,2}\s*(đ|vnđ|vnd|\M))'::text) AS bao_gia_n,
                    max(t_1.n) FILTER (WHERE t_1.l ~ '^\[[^]]+\] Khách: '::text AND NOT (length(t_1.l) <= 50 AND t_1.l !~ '\?'::text AND substr(t_1.l, 27) ~* '^\W*(dạ|vâng|ok|oke|okie|ừ|uk|vang|da|à|e|em|mình|cảm ơn|cám ơn|thank|thanks|tks|\(sticker\)|\s|,|\.|!|ạ|nhé|nha|shop|bạn|c|chị|anh)*\W*$'::text)) AS khach_n,
                    max(t_1.n) FILTER (WHERE t_1.l ~ '^\[[^]]+\] Sale'::text) AS sale_n,
                    (array_agg(substr(t_1.l, 2, 16) ORDER BY t_1.n DESC) FILTER (WHERE t_1.l ~ '^\[[^]]+\] Sale'::text))[1] AS sale_ts
                   FROM regexp_split_to_table("right"(s.full_thread, 6000), '\n'::text) WITH ORDINALITY t_1(l, n)) bg ON true
             LEFT JOIN LATERAL ( SELECT q.tin_luc
                   FROM qc_xac_nhan q
                  WHERE q.review_id = s.id AND q.la_xac_nhan
                  ORDER BY q.tin_luc DESC
                 LIMIT 1) xn ON true
          WHERE (k.ket = ANY (ARRAY['tiem_nang'::text, 'tu_choi'::text])) OR k.ket = 'chua_du'::text AND c.review_id IS NOT NULL
        ), y AS (
         SELECT x.ngay,
            x.ket,
            x.ly_do,
            x.danh_gia_luc,
            x.k_loai_khach,
            x.tom_tat,
            x.id,
            x.conv_date,
            x.page_name,
            x.conv_id,
            x.customer_name,
            x.phone,
            x.sale_name,
            x.customer_ask,
            x.sale_reply,
            x.verdict,
            x.issue,
            x.suggestion,
            x.severity,
            x.source_faq,
            x.reviewed_at,
            x.conv_at,
            x.full_thread,
            x.pancake_url,
            x.cham_boi,
            x.page_id,
            x.sai_quy_trinh,
            x.tg_phan_hoi_tb,
            x.tg_phan_hoi_max,
            x.tg_ngoai_gio,
            x.khach_id,
            x.noi_bo,
            x.ckt_id,
            x.ckt_ly_do,
            x.tin_cuoi,
            x.ai_cuoi,
            x.im_sau_bao_gia,
            x.khach_dung,
            x.ngay_im_sale,
            x.khach_cho,
            x.xn_luc,
            x.xn_qua_han,
            (now() AT TIME ZONE 'Asia/Ho_Chi_Minh'::text)::date - x.tin_cuoi::date AS ngay_im,
                CASE
                    WHEN x.verdict = 'loi_nen_tang'::text THEN 'dat'::text
                    WHEN x.ckt_id IS NOT NULL THEN 'tiem_nang'::text
                    WHEN x.ket = 'tu_choi'::text THEN 'dat'::text
                    WHEN x.xn_qua_han THEN 'dat'::text
                    WHEN x.im_sau_bao_gia THEN 'dat'::text
                    WHEN x.khach_dung THEN 'dat'::text
                    ELSE 'tiem_nang'::text
                END AS nhom
           FROM x
        )
 SELECT y.ngay,
    y.ket,
        CASE
            WHEN y.verdict = 'loi_nen_tang'::text THEN 'Lỗi nền tảng (không do Sale): '::text || COALESCE(NULLIF(y.issue, ''::text), 'không gửi được tin cho khách'::text)
            ELSE y.ly_do
        END AS ly_do,
    y.danh_gia_luc,
        CASE
            WHEN y.page_id ~~ 'pzl\_%'::text THEN 'zalo'::text
            WHEN y.page_id ~~ 'ttm\_%'::text THEN 'tiktok'::text
            ELSE 'facebook'::text
        END AS nen_tang,
    y.page_name AS kenh,
    y.page_id,
    y.conv_id AS pancake_conversation_id,
    COALESCE(y.khach_id, NULLIF(regexp_replace(y.conv_id, '^pzl_u_\d+_'::text, ''::text), y.conv_id)) AS khach_id,
    y.customer_name AS ten_khach,
    y.phone AS sdt,
    t.ten_nhan_su AS sale,
    y.sale_name AS sale_qc,
    y.pancake_url,
    y.ckt_id IS NOT NULL AS chua_khai_thac,
    y.ckt_ly_do AS ly_do_chua_khai_thac,
    y.nhom,
        CASE
            WHEN y.verdict = 'loi_nen_tang'::text THEN 'Lỗi nền tảng: không gửi được tin cho khách'::text
            WHEN y.ckt_id IS NOT NULL THEN 'Chưa khai thác hết (lỗi Sale)'::text
            WHEN y.ket = 'tu_choi'::text AND y.ly_do ~* 'đã mua|không mua|thôi không|cũng không có tiền'::text THEN 'Khách từ chối hẳn'::text
            WHEN y.ket = 'tu_choi'::text AND y.ly_do ~* 'đắt|cao quá|cao vậy|giá cao|so (chỗ|giá)|rẻ hơn|đủ tiền|đủ kinh tế'::text THEN 'Chê giá / chưa đủ tiền'::text
            WHEN y.ket = 'tu_choi'::text AND y.ly_do ~* 'không có|chỉ có|chỉ còn|khác mẫu|chưa ưng|không ưng'::text THEN 'Không có đúng hàng / chưa ưng mẫu'::text
            WHEN y.ket = 'tu_choi'::text THEN 'Khách từ chối'::text
            WHEN y.xn_qua_han THEN 'Sale xác nhận lại, khách không phản hồi sau 2 ngày'::text
            WHEN y.im_sau_bao_gia THEN 'Báo giá xong khách chưa phản hồi'::text
            WHEN y.khach_dung THEN ('Khách dừng: im '::text || y.ngay_im_sale) || ' ngày sau tin Sale'::text
            WHEN y.khach_cho THEN 'Đang mở: khách hỏi, chờ Sale'::text
            ELSE 'Đang mở: Sale đã đáp, chờ khách'::text
        END AS ly_do_nhom,
    (y.tin_cuoi AT TIME ZONE 'Asia/Ho_Chi_Minh'::text) AS tin_cuoi_luc,
    y.ngay_im,
    COALESCE(y.k_loai_khach,
        CASE
            WHEN NOT qc_page_si(y.page_name) THEN 'le'::text
            ELSE NULL::text
        END) AS loai_khach,
    y.xn_luc AS xac_nhan_luc,
    y.tom_tat
   FROM y
     LEFT JOIN qc_sale_ten t ON t.ten_pancake = y.sale_name
  WHERE (y.verdict <> 'khong_lien_quan'::text OR y.verdict IS NULL) AND NOT COALESCE(y.noi_bo, false);
