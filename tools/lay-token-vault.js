// LẤY TOKEN PANCAKE TỪ SUPABASE VAULT cho job kéo tin QC (anh Hải 05/12/2026: "m lấy token bên supabase của mkt, t gửi định kỳ,
// t cho phép m xài cùng"). App MKT giữ token ở vault.secrets 'pancake_session_token' (từ 03/12, MKT đổi bằng doi-khoa-pancake.ps1);
// hàm mkt_khoa_pancake() của MKT chỉ service_role gọi được → QC gọi bằng khoá riêng qc_cskh (secret key, quyền service_role). CHỈ ĐỌC.
// Ghi PANCAKE_KHOA vào GITHUB_ENV (che trong log bằng ::add-mask::); bước kéo dùng env.PANCAKE_KHOA || secrets.PANCAKE_SESSION_TOKEN
// → Supabase lỗi / MKT đổi hàm thì tự rơi về secret GitHub cũ. Không bao giờ làm đỏ job. KHÔNG in token.
// Monsieur Claude
const fs = require('fs');
const SB = 'https://bcrpxfvvjsjpvbksqzls.supabase.co';
const KHOA = process.env.QC_SUPABASE_KEY || '';
(async () => {
  if (!KHOA || !process.env.GITHUB_ENV) { console.log('Thiếu QC_SUPABASE_KEY / GITHUB_ENV → dùng secret GitHub.'); return; }
  for (let i = 0; i < 3; i++) {
    try {
      const r = await fetch(`${SB}/rest/v1/rpc/mkt_khoa_pancake`, { method: 'POST',
        headers: { apikey: KHOA, Authorization: 'Bearer ' + KHOA, 'Content-Type': 'application/json' }, body: '{}' });
      const t = r.ok ? await r.json() : null;
      if (typeof t === 'string' && /^eyJ[\w-]+\.[\w-]+\.[\w-]+$/.test(t)) {
        console.log('::add-mask::' + t);
        fs.appendFileSync(process.env.GITHUB_ENV, 'PANCAKE_KHOA=' + t + '\n');
        let han = '';
        try { const p = JSON.parse(Buffer.from(t.split('.')[1], 'base64url').toString()); if (p.exp) han = ' (hạn ' + new Date(p.exp * 1000).toISOString().slice(0, 10) + ')'; } catch (e) {}
        console.log('Đã lấy token Pancake từ Supabase Vault của app MKT' + han + '.');
        return;
      }
      console.log('Vault chưa có token / trả sai dạng (HTTP ' + r.status + ').');
      if (r.ok) break;
    } catch (e) { console.log('Lỗi gọi Supabase: ' + String(e && e.message || e).slice(0, 120)); }
    await new Promise(s => setTimeout(s, 2000 * (i + 1)));
  }
  console.log('→ dùng secret GitHub PANCAKE_SESSION_TOKEN (dự phòng).');
})().catch(() => {});
