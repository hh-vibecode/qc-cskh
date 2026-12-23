# App QC CSKH — hướng dẫn cho mọi phiên Claude (máy anh Hải LẪN phiên cloud)

- **ANH GỬI YÊU CẦU BẰNG HÌNH ẢNH → LÀM XONG LUÔN GỬI KÈM BẢN UPDATE NGẮN ĐỂ COPY** (anh Hải chốt 23/12/2026, áp cho mọi app, TRỪ Văn phòng ảo):
  cuối báo cáo đặt 1 khối ``` chứa tin nhắn gửi thẳng được cho người đã nhắn yêu cầu trong ảnh. Không đợi anh nhắc.
  Đánh số đúng theo các ý trong ảnh, mỗi ý 1 dòng: đã làm gì, xem / bấm ở đâu; ý nào chưa làm hoặc làm khác yêu cầu thì ghi rõ. KHÔNG xưng hô anh / chị / em / ạ trong khối. Lời thường, chữ trơn
  (không in đậm, bảng, thuật ngữ code), không đưa chuyện nội bộ (lỗi đã sửa, CSDL, câu hỏi chờ anh quyết). Phần kỹ thuật / rủi ro báo anh riêng, ngoài khối.

> **Việc đầu tiên mỗi phiên: `git pull` rồi đọc `VIEC.md`** — rồi xem Nhật ký chạy có dòng đỏ **"Tài liệu quy trình thay đổi"** không: có thì chạy `tools/kiem-tai-lieu.js --in`, so với luật, cập nhật `.claude/agents/cham-qc.md` + `routine/cham-cloud.md` + trang Logic (anh chốt 12/10: SOP / bảng giá anh sửa thì luật chấm phải theo). **Rồi chép luật từ báo sai tự xử lý** (15/10): `select id, luat_de_xuat from sale_review_report where luat_de_xuat <> '' and not luat_da_ghi` → thêm vào `.claude/agents/cham-qc.md` + `routine/cham-cloud.md` + trang Logic, xong `update … set luat_da_ghi = true` (sổ việc: mục tiêu, việc đang nợ, câu chờ anh chốt, luật dùng chung, nhật ký).
>
> **TỰ GHI SỔ — KHÔNG ĐỢI ANH DẶN (anh Hải chốt 29/9/2026, áp cho mọi phiên, nhất là phiên cloud):**
> - Anh giao việc mới → thêm ngay vào mục ĐANG NỢ của `VIEC.md`.
> - Anh chốt / quyết điều gì → ghi vào mục "ANH ĐÃ CHỐT" hoặc "QUY TẮC"; câu còn chờ anh trả lời → mục "ĐANG CHỜ ANH".
> - Xong việc → xoá khỏi ĐANG NỢ, ghi 1 dòng NHẬT KÝ (ngày, việc gì, kết quả đo được).
> - Ghi xong là **commit + push lên `main` ngay** — không để dồn tới cuối phiên (phiên cloud có thể bị dọn bất cứ lúc nào,
>   và các phiên khác — máy anh, cloud, tài khoản Claude khác — KHÔNG đọc được hội thoại của nhau, chỉ đọc được sổ).
> - Ngoại lệ: lịch chấm tự động (routine) KHÔNG sửa repo — kết quả của nó nằm trong CSDL.
> Phiên cloud KHÔNG đọc được bộ nhớ trên máy anh — mọi luật cần nhớ phải nằm trong repo (file này, `VIEC.md`,
> `.claude/agents/cham-qc.md`, `routine/cham-cloud.md`). Học được luật mới từ anh thì ghi vào đây / VIEC.md, đừng chỉ nhớ trong phiên.

> **LỌC TRƯỚC, XỬ LÝ SAU — ÁP CHO MỌI VIỆC (anh Hải 28/10/2026: "làm gì thì làm lọc qua trước, rồi xử lý đống tin nhắn đã qua bộ lọc thôi; sau làm gì cũng thế, không phải cứ cào hết vào"):**
> mọi bước gán Sale, tính thời gian, chấm, soát, thống kê, báo cáo, sửa hàng loạt CHỈ làm trên hội thoại ĐÃ QUA BỘ LỌC (`verdict <> 'khong_lien_quan'`).
> Tin không qua bộ lọc (khấn, nội bộ / NCC, spam, tin hệ thống, kết bạn…) chỉ LƯU để đối chiếu — không gán, không tính, không chấm lại.
> (Khác với bài học 1 "không lọc ở bước KÉO": kéo vẫn lưu đủ, nhưng XỬ LÝ thì lọc trước.) 28/10 suýt gán Sale cho 12.487 dòng, đúng ra chỉ 156.

## Người dùng & cách làm việc
- Làm bằng **tiếng Việt**, gọi người dùng là **anh** (anh Hải). Mọi thứ Claude tạo (file, commit, trang) ký **Monsieur Claude**.
- **MINH BẠCH TUYỆT ĐỐI (anh chốt 30/9/2026):** anh rất fair, không quan tâm Claude làm sai nhiều hay gặp vấn đề — điều anh cần
  là **không giấu giếm**. Luôn trình bày đầy đủ: lỗi mình đã gây ra (kể cả đã sửa), rủi ro / threat tiềm tàng, chỗ chưa chắc, chỗ
  đang tạm bợ, số liệu chưa kiểm được. Không tô hồng, không giảm nhẹ, không để anh tự phát hiện. "Cùng nhau giải quyết."
- **Tự làm, không giao việc cho anh**: chạy SQL, deploy, cấu hình được thì tự làm rồi báo. Chỉ nhờ anh khi thật sự bị chặn (quyền, đăng nhập tài khoản của anh, quyết nghiệp vụ) và nói rõ vì sao.
- Anh đã chốt thì LÀM, đừng hỏi lại. Việc định kỳ tự làm không hỏi (anh cấp quyền lâu dài 28/9).
- Tồn > ~50 dòng cần Sonnet chấm → **chia 2–3 agent `cham-qc` song song ngay từ đầu** (theo khoảng ngày, hoặc 1 đi cũ→mới + 1 đi mới→cũ), lô 40.
- Thao tác chạm tới khách (gửi tin, sửa đơn hàng loạt): chạy thử trước, báo số cho anh trước. QC chỉ ĐỌC Pancake.
- **Dọn ảnh / hồ sơ trình duyệt tạm ngay khi xong việc (anh chốt 25/11/2026):** chụp màn hình, mở Chrome/Edge bằng `--user-data-dir` trong Temp → làm xong việc nào xoá luôn ảnh + hồ sơ tạm của việc đó. 25/11 ổ C máy anh còn 9,8 GB vì ~219 hồ sơ tạm + 512 ảnh của các phiên Claude dồn lại.

## Chạy công cụ
- **Trên máy anh (Windows, không có node/gh):** `ELECTRON_RUN_AS_NODE=1 "D:/Microsoft VS Code/Code.exe" C:/Users/HP/Desktop/qc-cskh/tools/<file>.js …`
  — lệnh phải BẮT ĐẦU đúng tiền tố đó (không `cd … &&` phía trước) thì mới khớp quyền anh đã cấp. Khoá đọc từ `qc-keys.local.txt` (gitignore). Đẩy mã: `tools/push.js`.
- **Trên cloud:** `node tools/<file>.js …`. Khoá đọc từ biến môi trường của môi trường cloud (`QC_SUPABASE_KEY`, `PANCAKE_SESSION_TOKEN`, `SUPABASE_MGMT_TOKEN`, `SUPABASE_ANON_KEY`) — `tools/keys.js` tự lấy. Đẩy mã: `git push` bình thường (GitHub đã nối với tài khoản Claude của anh). Luôn `git pull` trước khi sửa.
- KHÔNG in giá trị khoá / token ra màn hình, không chép khoá vào repo, không commit file khoá.
- Công cụ chính: `tools/sql.js` (SQL quản trị), `tools/cham-luat.js` (chấm bằng luật, `--do` đo lệch), `tools/ghi-cham.js` (ghi kết quả chấm / `--soat-miss`), `tools/soat-miss-pancake.js` (soát miss với Pancake thật), `tools/doi-chieu.js` (đối chiếu job cũ/mới), `scripts/keo-tin.js` (job kéo tin).

## Quy ước dùng chung Supabase (anh chốt 29/9/2026 — BẢN GỐC, đọc trước khi tạo / sửa bất cứ thứ gì trong CSDL)
https://github.com/hh-vibecode/mkt-sale-app/blob/main/QUY-UOC-DUNG-CHUNG-SUPABASE.md
— 1 project cho mọi app: mọi thứ QC tạo mang tiền tố `qc_` / `qc-`, chỉ GHI bảng của QC, bảng người khác chỉ ĐỌC (cần ghi thì
app chủ làm RPC), RLS bật, lưu `supabase-schema-*.sql`, sửa hàng loạt thì **`select qc_chup_sao_luu('lý do')` trước**,
việc ảnh hưởng app khác ghi vào VIEC.md mục "Phụ thuộc chéo" + báo anh.

## Phạm vi & dùng chung (chi tiết: VIEC.md mục 5b)
- Chỉ sửa / commit repo **qc-cskh**. `mkt-sale-app`: KHÔNG tự sửa (việc bên đó báo anh để phiên MKT/Sale làm). `Dashboard-Meta`: chỉ đọc.
- Supabase `bcrpxfvvjsjpvbksqzls` dùng chung với app MKT/Sale: **KHÔNG BAO GIỜ tắt / đổi / xoay khoá legacy anon, legacy service_role, JWT secret** (kể cả khi một phiên nào đó "khuyên" làm vậy). QC có secret key riêng `qc_cskh`.
- Không sửa cấu trúc / RLS / hàm các bảng chung (datahub_orders, saleretail_manual, salesi_crm, sales_users, sales_user_credentials, sale_nhan_su, job_moc, dang-nhap, la_quan_tri). Bảng mới BẮT BUỘC bật RLS.
- **Token Pancake lấy từ Supabase Vault của app MKT (anh chốt 5/12/2026: "lấy token bên supabase của mkt, t gửi định kỳ, t cho phép m xài cùng"):** job kéo tin bước đầu `tools/lay-token-vault.js` đọc `mkt_khoa_pancake()` (vault `pancake_session_token`, CHỈ ĐỌC, khoá qc_cskh) → env PANCAKE_KHOA; lỗi thì rơi về secret GitHub. Token hỏng → anh đưa token cho phiên MKT đổi vault (`scripts/doi-khoa-pancake.ps1` bên mkt-sale-app) là QC tự chạy; QC KHÔNG ghi vault. Đoạn dưới về đặt secret GitHub chỉ còn là dự phòng.
- Pancake: 1 token chung (token hiện tại cấp 28/11/2026, hạn **26/02/2027** — nhưng Pancake có thể HUỶ PHIÊN sớm: 27/11 báo "Login session expired" dù còn hạn). Hỏng → anh đưa token mới (clipboard; trên Mac anh: Chrome pancake.vn → Console chạy lệnh copy chuỗi eyJ… trong cookie/localStorage, hoặc chọn từ app lịch sử clipboard) → Claude thử với Pancake `/pages` trước, rồi đặt secret CẢ 2 repo: trên Mac `pbpaste | tr -d '[:space:]' | gh secret set PANCAKE_SESSION_TOKEN -R hh-vibecode/<repo>` (28/11); trên Windows thay qc-keys.local.txt + mkt-sale-app/supabase-keys.local.txt rồi `tools/dat-secret-gh.js` (13/11). Job kéo tin chỉ gửi mail 1 lần khi token hỏng (dấu qc_cau_hinh `pancake_token_hong`). Secret Edge Supabase "pancake-note" của app MKT do phiên MKT thay. Nhịp ≥150 ms; tránh 6h/18h, 7h/18h, phút 0–10 mỗi giờ.
- Quota: đọc phần mới, không kéo `full_thread` hàng loạt, ghi theo lô `return=minimal`.
- **Chung project, tách phần xử lý (anh chốt 29/9: giữ 1 project, không tách — tách thêm ~10 USD/tháng máy chủ):** QC chỉ ghi bảng
  của QC (`sale_response_review`, `sale_review_report`, `qc_*`), hàm `qc_*`, lịch `qc-keo-*`. Mọi hàm `qc_*` có
  `statement_timeout` (20s, `qc_keo_tin` 5s) để lỗi / truy vấn nặng của QC không chiếm máy chủ làm chậm app MKT/Sale —
  hàm mới thêm thì chạy lại `supabase-gioi-han-qc.sql`.

## Trang Logic xử lý dữ liệu (anh chốt 7/10/2026 — BẮT BUỘC)
- **Mọi thay đổi về logic** (kéo, lọc, chấm, quy trình, thời gian phản hồi, gán Sale, công thức thẻ số…) phải **cập nhật luôn vào trang Cài đặt › Logic xử lý dữ liệu** (`logicPage()` trong index.html) cùng lần sửa, ghi ngày ở badge "Cập nhật". Không để trang Logic nói khác code.

## Giao diện (anh đã chốt — áp cho mọi trang / báo cáo / email)
- Font **Montserrat** (Google Fonts, subset vietnamese).
- **Không emoji trang trí.** Chỉ icon SVG (thẻ số, menu) + ký hiệu trên nút: ✏ ✓ ✕ ▶ ☰ ↺. Phân biệt bằng màu viền trái của thẻ.
- **Không đoạn chú thích dưới tiêu đề thẻ**; cần thì dùng badge gọn ("Cập nhật 16:23").
- **Bảng căn lề chuẩn**: cột số căn phải + `font-variant-numeric:tabular-nums`, tiêu đề cùng phía dữ liệu; 2 bảng đặt cạnh nhau phải gióng thẳng cột.
- **Thẻ số 3 thẻ / hàng**, mỗi hàng là một nhóm cùng chủ đề (không trộn đơn vị).
- Trang full màn, menu trái giống app MKT/Sale; bảng chi tiết 30 dòng / trang có phân trang.

## Số liệu
- **Lọc đúng nghiệp vụ rồi mới trình anh** — dòng không tính thì không đưa vào bảng; nghi ngờ thì tách riêng, nói rõ vì sao.
- Dựng / sửa số liệu: **đối chiếu với con số đã biết** (vd đếm thẳng SQL) trước khi báo xong, không chỉ "chạy không lỗi".
- **Không kiểm một mối nối bằng dữ liệu mượn từ chính bên kia.** Thiếu dữ liệu ≠ khớp; mặc định là NGỜ.
- **Lọc trước rồi mới xử lý** (anh chốt 28/10): mọi truy vấn xử lý / thống kê / sửa hàng loạt thêm `verdict <> 'khong_lien_quan'` trước tiên.
- **Kéo đủ rồi mới lọc** (anh chốt 7/10): job kéo tin không được bỏ lượt khách vì "không giống câu hỏi" — lưu hết, lọc ở bước xử lý. Kiểm job kéo bằng cách so với Pancake thật, không so với job cũ.
- Bảng cũ giữ lại có chủ đích — kiểm trước khi nói "mất dữ liệu".
- Đổi logic chấm: đo trước–sau trên dữ liệu thật (`cham-luat.js --do` phải lệch 0 mới được thêm luật).

## BÀI HỌC LỖI — CẤM LẶP LẠI (anh Hải 7/10/2026: "nhớ mấy cái sửa hôm nay, cấm mắc lỗi lại")
1. **Không lọc ở bước kéo** — bộ lọc ý định cũ bỏ sót ~36% tin khách (5–7/10). Kéo hết, lọc ở bước xử lý; lọc gì cũng hiện ở Nhật ký › Đối chiếu.
2. **Giờ trong thread = giờ Việt Nam** — ghi UTC làm trang + nhận xét lệch 7 tiếng (7/10). Chỉ dùng `gioThread` (keo-tin) / bản giống trong soat-lib; job tự kiểm, lệch là dừng.
3. **Không cắt chuỗi giữa emoji** — 4 lượt kéo 5/10 fail cả lô vì nửa emoji; `rest()` trong keo-tin làm sạch trước khi ghi, đừng gỡ.
4. **Mỗi dòng = cả hội thoại** (từ 1/10): không tách từng câu, chấm cả đoạn; đã chấm rồi thì giữ, chỉ chấm phần mới.
5. **Thời gian phản hồi**: phút làm việc 8h–17h30; khách nhắn ngoài giờ tính chờ TỪ 8h; nhãn "trả lời muộn nhất"; không có thẻ "ngoài giờ"; không dùng nhãn "Trả lời muộn N giờ" theo giờ thực.
6. **Không thừa hưởng mặc định của job cũ mà không kiểm** (bộ lọc, múi giờ đều từ job cũ). Kiểm job kéo bằng **Pancake thật**, không so với job cũ.
7. **Chỉ làm chuẩn từ tháng 10/2026** — không kéo / chấm bù tháng trước nếu anh không bảo.
8. **Việc dài (chấm > 50 dòng, kéo bù) chia nhiều luồng / agent song song ngay**, đừng để một luồng GitHub chạy 40 phút.
9. **Đổi logic = sửa luôn trang Logic** cùng lần.
11. **Chấm giá theo giá KiotViet từng mã** (`qc_tra_gia_kiot`), không theo bảng khoảng giá (ảnh chụp, đã cũ) — 9/10 chấm oan #50.
12. **Lượt kéo phải bắt cả tin Sale nhắn sau** khi khách không nhắn thêm (hội thoại chỉ Sale nhắn) — 9/10 sửa, trước đó phải chờ quét 18h35.
13. **Lượt "ok / cảm ơn / sticker" không được đè kết quả hội thoại thật** — 13/10: 10 hội thoại thật bị ẩn thành Không liên quan vì khách cảm ơn ở cuối. Khi gộp / cập nhật theo hội thoại, luôn hỏi "lượt mới có làm MẤT kết quả cũ không".
14. **Bình luận ↔ tin nhắn riêng nối bằng `khach_id`** — Sale nhắn riêng mà khách chưa nhắn lại vẫn phải vào dòng bình luận (13/10, báo sai #52).
15. **Báo sai đúng = phải thành luật** (anh Hải 27/10: "mấy cái chấm sai mà ngta feedback phải nhớ vào, chứ không phải để ấy"): xử lý báo sai (tay hay tự động) mà SỬA kết quả → BẮT BUỘC ghi `luat_de_xuat` + chép vào 2 file luật + Logic ngay (hàm `qc_tu_xu_ly_bao_sai` từ chối nếu thiếu). Báo #61/#62/#80–82 từng bị sửa tay mà không lưu luật.
16. **Miss = khách hỏi tiếp mà không ai trả lời** — cảm ơn / ok / ảnh / sticker sau câu trả lời của Sale không phải câu hỏi; soát miss lấy câu hỏi THẬT cuối làm mốc (27/10, #3219).
17. **Chống trùng theo KHÁCH, không theo hội thoại** (anh Hải 20/11: "để ý k bị dup data"): bình luận + tin nhắn riêng, tin Zalo có tên + không tên của cùng Sale là CÙNG 1 khách / 1 Sale — mọi số liệu đưa đi (tiềm năng, phản hồi ngày) gộp theo page + khach_id. TikTok: bình luận đuôi số, tin nhắn riêng đuôi mã hoá (`qc_la_inbox`). 20/11 view phản hồi ngày thừa 818 dòng, tiềm năng thừa 26.
18. **Đổi view app khác đọc → đo tốc độ trước khi thay** (vai trò authenticated giới hạn 8 giây): tạo view tên tạm, so thời gian với bản cũ, rồi mới thay. 20/11 bản gộp đầu tham chiếu kết quả trung gian 2 lần → 30 giây, chạy thật ~15 phút mới phát hiện, đã trả bản cũ rồi viết lại.
10. **Không bao giờ ghi đè full_thread** — mọi chỗ ghi (kéo tin, soát miss, vá) phải NỐI bằng `ghepThread`. 8/10 soát miss ghi đè làm mất đoạn đầu → AI chấm sai (báo sai #45).

## Chấm
- Luật chấm đầy đủ: `.claude/agents/cham-qc.md` (phiên trên máy / agent) và `routine/cham-cloud.md` (lịch chấm cloud mỗi giờ — từ 30/11 chỉ giữ luật chấm / soát miss / cách ghi; tiềm năng + xác nhận, chưa khai thác hết, báo sai, nhân sự ở file phụ `routine/cham-cloud-*.md`, chỉ đọc khi lượt có việc đó — cho đỡ tốn lượt dùng). Sửa luật thì sửa CẢ HAI, luật thuộc mục nào thì sửa đúng file phụ đó.
- Chỉ quan tâm **tin khách hỏi mua**. Lời khấn "Nam mô…", tương tác, chat nội bộ → `khong_lien_quan`, ẩn khỏi trang.
- Bình luận ↔ tin nhắn là 2 luồng riêng: tìm inbox của chính khách đó; có Sale nhắn riêng thì chấm cả đoạn tin nhắn, không có mới là miss.
- **Gán Sale (anh chốt 28/10, bỏ gán cứng):** tên người trả lời trên Pancake; không phân biệt được người → theo thương hiệu: Hiền Thủy + TTV = Vân Ngọc · Shidai (gồm Thời Đại) = Nguyên Khánh · Chánh Tâm = Lệ (trigger `qc_sale_theo_thuong_hieu`, chỉ cho dòng đã qua bộ lọc). **23/11:** lượt chưa có Sale trả lời → lấy người CÓ TÊN nhắn gần nhất trong full_thread trước khi theo thương hiệu (FB/TikTok bỏ tin "Sale:" không tên = chào tự động; Zalo cá nhân tin không tên = chủ Zalo).
- Sale đã nhắn lại (dù muộn bao lâu) = **muộn**, không phải miss. Lỗi KHÔNG do Sale (vd Facebook chặn không nhắn được) → verdict `loi_nen_tang` (Lỗi nền tảng), chỉ gắn khi có căn cứ — anh chốt 1/10.
- **2 lịch chấm cloud (anh chốt 21/10, anh có 2 tài khoản Claude):** CHÍNH trig_016fSohzMtudxRE1Y3th5S4R (tài khoản Monsieur Henry, phút 50, 7h50–22h50 VN từ 23/11) · DỰ PHÒNG trig_01KkiVcyVinHtNPk3yyBARbZ (tài khoản MONSIEUR HENRY 2, phút 20, 8h20–23h20 VN từ 23/11 — chỉ chấm khi lô còn tồn, tức lịch chính hết lượt / dừng; tải routine/cham-cloud.md qua raw.githubusercontent vì tài khoản 2 chưa nối GitHub). · **BỔ SUNG (23/11) trig_015z9pM2BXw2g8QBi6m8rsvE** (tài khoản Hoàng Hải — gmail cá nhân, môi trường QC, phút 35, 8h35–23h35 VN — kiểm nhanh, chỉ làm khi 2 lịch kia để tồn; tải luật qua raw.githubusercontent). Mỗi phiên chỉ xem / sửa được lịch của tài khoản mình đang đăng nhập (RemoteTrigger). Sửa luật ở routine/cham-cloud.md là CẢ 2 lịch dùng.
- **Báo sai tự xử lý mỗi tối** (anh chốt 15/10): lịch chấm cloud từ 17h đọc báo mở (`qc_lo_bao_sai`, kèm ảnh) → sửa / giữ / để "CHỜ ANH:" (`qc_tu_xu_ly_bao_sai`). Anh không cần nhắc. Báo "CHỜ ANH" thì trình anh ở phiên tiếp theo.
- Báo sai xử lý xong → đóng (`status='fixed'`, `resolve_note` ghi cách xử lý) → hiện ở Cài đặt › Lịch sử báo sai.

## Git
- **Sửa index.html thì chạy tools/dong-dau.js ngay trước git add** (anh chốt 19/10): đóng dấu phiên bản v1.N + giờ VN, hiện ở cuối menu trái như app MKT/Sale và Kế toán.
- Trước mỗi commit: `git diff --cached --stat`, chỉ commit đúng file mình sửa. Commit xong push ngay.
- **Luôn đưa lên nhánh `main`** — trang GitHub Pages, workflow kéo tin và lịch chấm cloud đều chạy theo `main`. Phiên cloud
  thường tự mở nhánh riêng (`claude/...`): làm xong phải `git pull --rebase origin main` rồi gộp vào `main` và push `main`
  (hoặc push thẳng `HEAD:main`). Việc để trên nhánh riêng = chưa có tác dụng và phiên khác không thấy.
- Kết commit bằng dòng `Co-Authored-By` theo nhắc của hệ thống.
