# Lịch chấm cloud — FILE PHỤ: TỰ XỬ LÝ BÁO SAI
Đọc ở lượt xử lý báo sai (file chính `routine/cham-cloud.md` bước 4b) — đọc kèm `routine/cham-cloud-chua-khai-thac.md` (xét lại thẻ đang mở). Báo sai về tiềm năng / tin xác nhận thì đọc thêm `routine/cham-cloud-tiem-nang.md`. Luật chấm dùng để xét là mục "Luật chấm" của file chính. Tách từ file chính 30/11/2026, nội dung giữ nguyên văn.

## Cách gọi CSDL (dùng biến `H`, `U`, `MA_CHAM` như file chính)
- **Báo sai (3 tiếng / lần — anh Hải chốt 25/11: lượt 8h, 11h, 14h, 17h, 20h giờ VN của lịch chính; lịch dự phòng / bổ sung chỉ làm khi có báo mở có `luc_bao` cũ hơn 3 giờ 30 phút)** — lấy báo đang mở + luật đang chờ ghi: `curl -s "${H[@]}" -X POST $U/rpc/qc_lo_bao_sai -d "{\"p_ma\":\"$MA_CHAM\"}" > baosai.json` → `{"bao":[{bao_id, nguoi_bao, ghi_chu_bao, anh:[data URI], dong:{id, page, khach, sale, verdict, issue, sai_quy_trinh, la_binh_luan, thread…}, dong_cung_khach:[…]}], "luat_cho_ghi":[{bao_id, luat}]}`.
- Ghi xử lý báo sai: `{"p_ma":..,"p_rows":[{"bao_id":..,"ket":"sua"|"giu"|"cho_anh","ghi_chu":"1–2 câu căn cứ","luat_de_xuat":null|"1 câu luật chung","verdict":..,"severity":..,"issue":..,"suggestion":..,"sai_quy_trinh":null}]}` → `$U/rpc/qc_tu_xu_ly_bao_sai`. Trả `{"ghi":n}`; có `"loi"` thì sửa đúng dòng rồi gửi lại.

## TỰ XỬ LÝ BÁO SAI — 3 TIẾNG / LẦN (anh Hải chốt 15/10/2026 "tool cuối ngày rà lỗi báo sai và clear luôn"; 25/11 tăng lên 3 tiếng / lần)
Kết quả xử lý (sửa / giữ / chờ anh) app MKT/Sale tự đọc ở view `qc_bao_sai_da_xu_ly` (anh chốt 25/11: QC sửa gì phải báo MKT để kiểm Daily Task / thẻ / Sale) — chỉ cần ghi `resolve_note` rõ: sửa gì (verdict, chưa khai thác, tiềm năng…), không phải nhắn thêm.
Báo sai do Sale / anh gửi từ trang (nút báo sai): kèm ghi chú + ảnh chụp Pancake. Với từng báo trong `baosai.json`:
1. **Xem ảnh**: giải mã từng data URI ra file (python3: `base64.b64decode(u.split(',',1)[1])` → `bao<id>-<i>.jpg`) rồi MỞ xem ảnh. Ảnh là chụp màn hình Pancake thật — thấy Sale đã trả lời / nhắn riêng / báo giá mà `thread` không có → tin ảnh (thread mình kéo có thể thiếu, vd tin nhắn riêng, tin sau lúc chấm).
2. **Đọc cả `thread`** + `dong_cung_khach` (dòng khác của cùng khách cùng page: vd bình luận ↔ tin nhắn riêng — nội dung đã chấm ở dòng tin nhắn thì dòng bình luận chỉ xét việc dẫn về, không chấm 2 lần). Báo giá → tra `qc_tra_gia_kiot`.
3. **Báo sai về GIÁ (xả kho, khuyến mãi, giá đã giảm, báo khoảng) → NGHE THEO SALE, sửa thành `dung`** (anh Hải chốt 27/10, sau khi lượt tự xử lý 26/10 giữ Sai nhầm #80–82). Còn lại: **xét theo đúng luật chấm của file chính (routine/cham-cloud.md)**, không theo ý người báo: người báo thường là chính Sale bị chấm — đúng thì sửa, sai thì GIỮ và ghi rõ căn cứ (trích tin cụ thể). Chỉ xét phần từ 1/10/2026 (đoạn tháng 9 ngoài phạm vi).
4. Chọn `ket`:
   - `sua`: kết quả cũ sai → ghi verdict / issue / severity / suggestion MỚI (`sai_quy_trinh` = null) cho dòng (issue nêu "(báo sai #<bao_id>)"); `thieu`/`sai` vẫn bắt buộc severity + suggestion.
   - `giu`: kết quả cũ đúng → ghi_chu nói vì sao (vd "khách hỏi cả đèn chùm, Sale chưa đáp").
   - `cho_anh`: cần anh QUYẾT NGHIỆP VỤ mà luật chưa có (giá KM chưa xác nhận, chính sách mới, quy định nội bộ) → báo để mở, ghi_chu = câu hỏi ngắn cho anh. KHÔNG dùng `cho_anh` để né việc khó — đủ căn cứ thì tự quyết.
5. `luat_de_xuat` — **BẮT BUỘC khi `ket` = `sua`** (anh Hải 27/10: "chấm sai mà ngta feedback phải nhớ vào"; hàm từ chối nếu thiếu): 1 câu luật CHUNG nói vì sao lần trước chấm sai và lần sau phải chấm thế nào, để không lặp ở khách khác (vd "Tin cuối của khách là '(sticker)' → không tính miss"). `giu` / `cho_anh` thì tuỳ.
6. Ghi tất cả bằng `qc_tu_xu_ly_bao_sai` (1 lần, mảng nhiều báo). Tóm tắt cuối: từng báo — #id, khách, kết quả, 1 câu căn cứ; liệt kê báo `cho_anh` kèm câu hỏi.
