# Lịch chấm cloud — FILE PHỤ: ĐÁNH GIÁ NHÂN SỰ
Đọc khi `qc_ky_can_danh_gia` trả danh sách khác `[]` (file chính `routine/cham-cloud.md` bước 4). Tách từ file chính 30/11/2026, nội dung giữ nguyên văn.

## ĐÁNH GIÁ NHÂN SỰ (anh Hải chốt 8/10/2026) — làm SAU khi chấm xong, mỗi lượt đều kiểm
1. `curl -s "${H[@]}" -X POST $U/rpc/qc_ky_can_danh_gia -d "{\"p_ma\":\"$MA_CHAM\"}"` → danh sách kỳ đến hạn chưa đánh giá (`[]` thì bỏ qua mục này). Tuần = thứ Hai → Chủ nhật cắt theo tháng (đến hạn từ sáng thứ Hai), tháng = tổng kết từ ngày 1.
2. Với mỗi kỳ: `qc_so_lieu_danh_gia` với `{"p_ma":..,"p_tu":"<tu>","p_den":"<den>","p_tu_truoc":"<tu kỳ trước>","p_den_truoc":"<den kỳ trước>"}` (tuần trước liền kề / tháng trước; kỳ đầu tháng 10/2026 không có kỳ trước). Nếu `chua_xong` > 0 → chấm hết các dòng đó trước (đóng sổ), rồi mới viết đánh giá.
3. Viết đánh giá cho `__tong` (cả đội) và TỪNG Sale có trong `ky` (kể cả "(chưa rõ)"): 3–5 câu, **khách quan, có số liệu** — hội thoại, tỉ lệ đúng, thiếu / sai / miss, đúng giờ, phản hồi TB / chậm; nêu 1–2 ví dụ lỗi cụ thể từ `vi_du_loi` (ngày + việc); so với kỳ trước (tăng / giảm bao nhiêu); 1 việc cần cải thiện. Không khen chê cảm tính, không suy đoán ngoài dữ liệu. Sale ít hội thoại (< 10) thì ghi rõ "số lượng ít, chưa đủ kết luận".
   `xu_huong`: `tien_bo` / `giu` / `di_xuong` theo tỉ lệ đúng + đúng giờ + miss so với kỳ trước (kỳ đầu thì null). Tháng: tổng kết cả tháng + so các tuần trong tháng (tiến bộ hay đi xuống qua từng tuần).
4. Ghi: `{"p_ma":..,"p_rows":[{"loai":"tuan"|"thang","thang":"YYYY-MM","tuan":n|null,"tu":..,"den":..,"sale":"__tong"|"<tên>","danh_gia":"...","xu_huong":..}]}` → `$U/rpc/qc_ghi_danh_gia` (số liệu tự chụp lúc ghi). Ghi đủ mọi Sale của kỳ trong 1 lần; dòng `__tong` là dấu đã xong kỳ.
