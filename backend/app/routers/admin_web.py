"""Dedicated Web Admin Dashboard served at /admin for staff moderation & analytics."""

from __future__ import annotations

from fastapi import APIRouter
from fastapi.responses import HTMLResponse

router = APIRouter(tags=["Admin Web Portal"])

ADMIN_HTML = """<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>MyInvestIn — Admin Dashboard</title>
  <style>
    :root { --primary:#08788a; --primary-dark:#054e5d; --gold:#cba135; --navy:#0f172a; --bg:#f8fafc; --border:#e2e8f0; }
    * { box-sizing: border-box; font-family: system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif; }
    body { margin: 0; background: var(--bg); color: var(--navy); }
    .topbar { background: #fff; border-bottom: 1px solid var(--border); padding: 14px 24px; display: flex; align-items: center; justify-content: space-between; position: sticky; top: 0; z-index: 10; }
    .brand { display: flex; align-items: center; gap: 10px; font-weight: 900; font-size: 20px; }
    .badge { background: #eaf5f6; color: var(--primary); padding: 4px 10px; border-radius: 99px; font-size: 12px; font-weight: 700; }
    .wrap { max-width: 1120px; margin: 24px auto; padding: 0 18px; }
    .card { background: #fff; border: 1px solid var(--border); border-radius: 16px; padding: 20px; margin-bottom: 18px; }
    .btn { background: var(--primary); color: #fff; border: none; padding: 10px 16px; border-radius: 10px; font-weight: 700; cursor: pointer; }
    .btn:hover { background: var(--primary-dark); }
    .btn-outline { background: #fff; color: var(--primary); border: 1px solid var(--primary); padding: 7px 12px; border-radius: 8px; font-weight: 700; cursor: pointer; font-size: 12px; }
    .btn-danger { background: #fee4e2; color: #b42318; border: none; padding: 7px 12px; border-radius: 8px; font-weight: 700; cursor: pointer; font-size: 12px; }
    input { width: 100%; padding: 11px 14px; border: 1px solid #cbd5e1; border-radius: 10px; margin-bottom: 12px; font-size: 14px; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 14px; margin-bottom: 20px; }
    .kpi { background: #fff; border: 1px solid var(--border); border-radius: 14px; padding: 16px; }
    .kpi-label { font-size: 12px; color: #64748b; font-weight: 600; }
    .kpi-val { font-size: 26px; font-weight: 900; color: var(--primary); margin-top: 6px; }
    table { width: 100%; border-collapse: collapse; font-size: 13px; }
    th, td { text-align: left; padding: 11px 10px; border-bottom: 1px solid var(--border); }
    th { color: #64748b; font-size: 11px; text-transform: uppercase; letter-spacing: 0.5px; }
    .pill { display: inline-block; padding: 3px 9px; border-radius: 99px; font-size: 11px; font-weight: 700; }
    .pill-ok { background: #e8f5ee; color: #146c43; }
    .pill-warn { background: #fff5de; color: #a8872b; }
    .tabs { display: flex; gap: 8px; margin-bottom: 16px; flex-wrap: wrap; }
    .tab { padding: 8px 14px; border-radius: 10px; border: 1px solid var(--border); background: #fff; font-weight: 700; cursor: pointer; font-size: 13px; }
    .tab.active { background: var(--primary); color: #fff; border-color: var(--primary); }
  </style>
</head>
<body>
  <div class="topbar">
    <div class="brand">
      <span>my<span style="color:#08788a">invest</span><span style="color:#cba135">in</span></span>
      <span class="badge">Admin Portal</span>
    </div>
    <div id="topActions" style="display:none;gap:10px;align-items:center;">
      <span id="adminEmail" style="font-size:13px;color:#64748b;"></span>
      <button class="btn-outline" onclick="logout()">Sign out</button>
    </div>
  </div>

  <div class="wrap">
    <div id="loginBox" class="card" style="max-width:420px;margin:40px auto;">
      <h2 style="margin-top:0;">Admin Sign In</h2>
      <p style="font-size:13px;color:#64748b;">Sign in with staff admin credentials to approve listings, verify agents &amp; review reports.</p>
      <input id="email" value="admin@myinvestin.co.uk" placeholder="Admin email" />
      <input id="pass" type="password" value="Admin2026!" placeholder="Password" />
      <button class="btn" style="width:100%;" onclick="login()">Sign In to Admin Dashboard</button>
      <p id="err" style="color:#b42318;font-size:13px;margin-top:10px;"></p>
    </div>

    <div id="dashBox" style="display:none;">
      <div id="kpis" class="grid"></div>
      <div class="tabs">
        <button class="tab active" onclick="showTab('props', this)">Properties Moderation</button>
        <button class="tab" onclick="showTab('users', this)">Agents &amp; Users</button>
        <button class="tab" onclick="showTab('evidence', this)">Verification Docs</button>
        <button class="tab" onclick="showTab('reports', this)">Listing Reports</button>
        <button class="tab" onclick="showTab('emails', this)">Email Alerts &amp; Logs</button>
      </div>
      <div class="card" id="tabBody"></div>
    </div>
  </div>

  <script>
    let token = localStorage.getItem('mi_admin_token') || '';
    let currentTab = 'props';

    async function api(path, opts = {}) {
      const res = await fetch(path, {
        ...opts,
        headers: { 'Content-Type': 'application/json', ...(token ? { 'Authorization': 'Bearer ' + token } : {}), ...(opts.headers || {}) }
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.detail || 'Request failed');
      return data;
    }

    async function login() {
      document.getElementById('err').textContent = '';
      try {
        const data = await api('/api/auth/login', {
          method: 'POST',
          body: JSON.stringify({ email: document.getElementById('email').value, password: document.getElementById('pass').value })
        });
        if (data.user.role !== 'admin') throw new Error('Account does not have admin role.');
        token = data.access_token;
        localStorage.setItem('mi_admin_token', token);
        document.getElementById('adminEmail').textContent = data.user.email;
        await loadAll();
      } catch (e) {
        document.getElementById('err').textContent = e.message;
      }
    }

    function logout() {
      token = '';
      localStorage.removeItem('mi_admin_token');
      document.getElementById('dashBox').style.display = 'none';
      document.getElementById('topActions').style.display = 'none';
      document.getElementById('loginBox').style.display = 'block';
    }

    async function loadAll() {
      try {
        const ov = await api('/api/admin/overview');
        document.getElementById('loginBox').style.display = 'none';
        document.getElementById('dashBox').style.display = 'block';
        document.getElementById('topActions').style.display = 'flex';
        document.getElementById('kpis').innerHTML = [
          ['Total Users', ov.total_users],
          ['Agents & Owners', ov.agents_and_owners],
          ['Live Properties', ov.live_properties],
          ['Pending Review', ov.pending_properties],
          ['Enquiries', ov.total_inquiries],
          ['Reports', ov.total_reports]
        ].map(([k,v]) => `<div class="kpi"><div class="kpi-label">${k}</div><div class="kpi-val">${v}</div></div>`).join('');
        await renderTab();
      } catch (e) {
        logout();
      }
    }

    async function showTab(t, btn) {
      currentTab = t;
      document.querySelectorAll('.tab').forEach(b => b.classList.remove('active'));
      if (btn) btn.classList.add('active');
      await renderTab();
    }

    async function renderTab() {
      const box = document.getElementById('tabBody');
      if (currentTab === 'props') {
        const items = await api('/api/admin/properties');
        box.innerHTML = `<table><thead><tr><th>ID</th><th>Title</th><th>City</th><th>Price</th><th>Status</th><th>Actions</th></tr></thead><tbody>
          ${items.map(p => `<tr>
            <td>#${p.id}</td>
            <td><b>${p.title}</b><div style="color:#64748b;font-size:11px;">${p.owner ? p.owner.name : ''}</div></td>
            <td>${p.city}</td>
            <td>£${Math.round(p.price).toLocaleString()}</td>
            <td><span class="pill ${p.is_approved ? 'pill-ok' : 'pill-warn'}">${p.is_approved ? 'Live' : 'Pending'}</span></td>
            <td style="display:flex;gap:6px;">
              <button class="btn-outline" onclick="toggleProp(${p.id}, ${!p.is_approved})">${p.is_approved ? 'Unapprove' : 'Approve'}</button>
              <button class="btn-outline" onclick="toggleFeature(${p.id}, ${p.is_approved}, ${!p.is_featured})">${p.is_featured ? 'Unfeature' : 'Feature'}</button>
            </td>
          </tr>`).join('')}</tbody></table>`;
      } else if (currentTab === 'users') {
        const users = await api('/api/admin/users');
        box.innerHTML = `<table><thead><tr><th>Name</th><th>Email</th><th>Role</th><th>Verified</th><th>Action</th></tr></thead><tbody>
          ${users.map(u => `<tr>
            <td><b>${u.name}</b></td>
            <td>${u.email}</td>
            <td>${u.role.toUpperCase()}</td>
            <td><span class="pill ${u.agent_verified || u.proof_verified ? 'pill-ok' : 'pill-warn'}">${u.agent_verified || u.proof_verified ? 'Verified' : 'Unverified'}</span></td>
            <td><button class="btn-outline" onclick="verifyUser('${u.id}', ${!(u.agent_verified || u.proof_verified)})">${u.agent_verified || u.proof_verified ? 'Revoke Verify' : 'Verify Partner'}</button></td>
          </tr>`).join('')}</tbody></table>`;
      } else if (currentTab === 'evidence') {
        const docs = await api('/api/admin/evidence');
        box.innerHTML = docs.length ? `<table><thead><tr><th>Ref</th><th>Property</th><th>Submitted By</th><th>File</th></tr></thead><tbody>
          ${docs.map(d => `<tr><td><b>${d.reference}</b></td><td>${d.property_title || '#' + d.property_id}</td><td>${d.user_email || d.user_id}</td><td>${d.filename}</td></tr>`).join('')}
        </tbody></table>` : '<p style="color:#64748b;">No ownership / authority-to-act documents uploaded yet.</p>';
      } else if (currentTab === 'reports') {
        const rpts = await api('/api/admin/reports');
        box.innerHTML = rpts.length ? `<table><thead><tr><th>Ref</th><th>Property</th><th>Reason</th><th>Date</th></tr></thead><tbody>
          ${rpts.map(r => `<tr><td><b>${r.reference}</b></td><td>${r.property_title || '#' + r.property_id}</td><td>${r.reason}</td><td>${r.created_at}</td></tr>`).join('')}
        </tbody></table>` : '<p style="color:#64748b;">No open listing reports.</p>';
      } else {
        const logs = await api('/api/admin/email-logs');
        box.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:14px;flex-wrap:wrap;gap:10px;">
          <div style="font-size:13px;color:#64748b;">Recent login notifications, welcome emails &amp; daily property alerts</div>
          <button class="btn" onclick="triggerDigests()">Send Daily Property Emails Now</button>
        </div>` + (logs.length ? `<table><thead><tr><th>Recipient</th><th>Type</th><th>Subject</th><th>Status</th><th>Time</th></tr></thead><tbody>
          ${logs.map(l => `<tr><td>${l.to_email}</td><td>${l.email_type}</td><td>${l.subject}</td><td><span class="pill ${l.status === 'sent' ? 'pill-ok' : 'pill-warn'}">${l.status}</span></td><td style="font-size:11px;color:#64748b;">${l.created_at}</td></tr>`).join('')}
        </tbody></table>` : '<p style="color:#64748b;">No emails logged yet.</p>');
      }
    }

    async function triggerDigests() {
      const res = await api('/api/admin/alerts/send-digests', { method: 'POST' });
      alert(`Digests processed: ${res.processed} | Sent: ${res.sent} | No SMTP config: ${res.skipped_no_smtp}`);
      await renderTab();
    }

    async function toggleProp(id, approve) {
      await api(`/api/admin/properties/${id}/approval`, { method: 'PATCH', body: JSON.stringify({ is_approved: approve }) });
      await loadAll();
    }
    async function toggleFeature(id, approved, feat) {
      await api(`/api/admin/properties/${id}/approval`, { method: 'PATCH', body: JSON.stringify({ is_approved: approved, is_featured: feat }) });
      await loadAll();
    }
    async function verifyUser(id, val) {
      await api(`/api/admin/users/${id}`, { method: 'PATCH', body: JSON.stringify({ agent_verified: val, proof_verified: val }) });
      await loadAll();
    }

    if (token) loadAll();
  </script>
</body>
</html>
"""


@router.get("/admin", response_class=HTMLResponse)
def admin_web_portal() -> str:
    """Serve the MyInvestIn Web Admin Dashboard."""
    return ADMIN_HTML
