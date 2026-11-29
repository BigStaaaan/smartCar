import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../../../services/api';
import './overview.css';

type RequestItem = {
  id: string | null;
  firebaseUid: string;
  fullName: string;
  email: string;
  accountType: string;
  university: string;
  universityEmail: string | null;
  faculty: string | null;
  status: 'not_submitted' | 'pending' | 'approved' | 'declined';
  submittedAt: string | null;
};

function initials(name?: string) {
  const parts = String(name || 'U').trim().split(/\s+/);
  return parts.slice(0, 2).map((p) => p[0]?.toUpperCase() || '').join('') || 'U';
}

export default function OverviewPage() {
  const [requests, setRequests] = useState<RequestItem[]>([]);
  const [timeframe, setTimeframe] = useState<'Day' | 'Week' | 'Month' | 'Term'>('Day');
  const [loading, setLoading] = useState(false);

  async function loadOverview() {
    setLoading(true);
    try {
      const res = await api.get('/verification/admin/requests', {
        params: { status: 'ALL' },
      });
      setRequests((res.data.requests as RequestItem[]) ?? []);
    } catch {
      // keep existing state on transient error
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadOverview();
  }, []);

  async function quickApprove(firebaseUid: string) {
    setLoading(true);
    try {
      await api.post(`/verification/admin/requests/${firebaseUid}/decision`, {
        decision: 'APPROVED',
      });
      await loadOverview();
    } finally {
      setLoading(false);
    }
  }

  const stats = useMemo(() => {
    const total = requests.length;
    const pendingList = requests.filter((r) => r.status === 'pending');
    const approved = requests.filter((r) => r.status === 'approved').length;
    const declined = requests.filter((r) => r.status === 'declined').length;
    const students = requests.filter((r) => r.accountType !== 'staff').length;
    const staff = requests.filter((r) => r.accountType === 'staff').length;
    const approvalRate =
      approved + declined > 0 ? Math.round((approved / (approved + declined)) * 100) : 100;
    return { total, pendingList, approved, declined, students, staff, approvalRate };
  }, [requests]);

  return (
    <div className="ov-page">
      <section className="ov-hero" aria-label="Campus Transit Hero">
        <div className="ov-hero-float" aria-hidden="true">
          <svg viewBox="0 0 128 128" fill="none" className="ov-hero-svg">
            <path
              d="M64 12C40.804 12 22 30.804 22 54C22 79.5 52.5 106.2 61.2 113.6C62.8 115 65.2 115 66.8 113.6C75.5 106.2 106 79.5 106 54C106 30.804 87.196 12 64 12Z"
              fill="#3A3FE5"
            />
            <path
              d="M40 58L45.5 43.5C46.7 40.2 49.8 38 53.3 38H74.7C78.2 38 81.3 40.2 82.5 43.5L88 58V67C88 68.7 86.7 70 85 70H81C79.3 70 78 68.7 78 67V65H50V67C50 68.7 48.7 70 47 70H43C41.3 70 40 68.7 40 67V58Z"
              fill="#FFFFFF"
            />
            <path d="M48 52L51.2 43.5H76.8L80 52H48Z" fill="#5352B7" />
            <path
              d="M44 79C53 84 75 84 84 79"
              stroke="#C2C1FF"
              strokeWidth="4"
              strokeLinecap="round"
            />
          </svg>
        </div>

        <div className="ov-eyebrow-row">
          <span className="ov-pill-eyebrow">OPERATIONS CONTROL</span>
          <span className="ov-dot" />
          <span className="ov-sync-text">
            {loading ? 'Syncing live data...' : 'Live synced with MySQL'}
          </span>
        </div>

        <h1 className="ov-hero-title">Campus Transit Overview</h1>
        <p className="ov-hero-sub">
          Real-time university verification, carpool volume, and UIZ campus hub telemetry.
        </p>

        <div className="ov-header-actions">
          <span className="ov-chip-info">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className="ov-inline-svg" aria-hidden="true">
              <circle cx="12" cy="12" r="2" />
              <path d="M16.24 7.76a6 6 0 0 1 0 8.49m-8.48-.01a6 6 0 0 1 0-8.49m11.31-2.82a10 10 0 0 1 0 14.14m-14.14 0a10 10 0 0 1 0-14.14" />
            </svg>
            Mesh Network: Active (4 Hubs)
          </span>
          <button type="button" className="ov-btn-primary" onClick={loadOverview} disabled={loading}>
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className="ov-inline-svg" aria-hidden="true">
              <polyline points="23 4 23 10 17 10" />
              <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10" />
            </svg>
            Refresh Overview
          </button>
        </div>
      </section>

      <div className="ov-kpi-grid">
        <div className="ov-kpi-card">
          <div className="ov-kpi-top">
            <span>TOTAL SUBMISSIONS</span>
            <span className="ov-kpi-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
                <circle cx="9" cy="7" r="4" />
                <path d="M22 21v-2a4 4 0 0 0-3-3.87" />
                <path d="M16 3.13a4 4 0 0 1 0 7.75" />
              </svg>
            </span>
          </div>
          <div className="ov-kpi-val">{stats.total}</div>
          <div className="ov-kpi-sub">
            {stats.students} Students · {stats.staff} Staff
          </div>
          <div className="ov-progress-track">
            <div
              className="ov-progress-fill"
              style={{ width: `${stats.total ? (stats.students / stats.total) * 100 : 80}%` }}
            />
          </div>
        </div>

        <div className="ov-kpi-card">
          <div className="ov-kpi-top">
            <span>PENDING ID REVIEWS</span>
            <span className="ov-kpi-icon warn" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <rect x="3" y="5" width="18" height="14" rx="2" />
                <circle cx="9" cy="11.5" r="2" />
                <path d="M6.5 16a3 3 0 0 1 5 0" />
                <path d="M14.5 10h3.5M14.5 14h3.5" />
              </svg>
            </span>
          </div>
          <div className="ov-kpi-val danger">{stats.pendingList.length}</div>
          <div className="ov-kpi-footer">
            <span className="ov-kpi-sub">Awaiting manual review</span>
            <Link to="/verification" className="ov-review-cta">
              <span>Review Queue</span>
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" className="ov-cta-arrow" aria-hidden="true">
                <line x1="5" y1="12" x2="19" y2="12" />
                <polyline points="12 5 19 12 12 19" />
              </svg>
            </Link>
          </div>
        </div>

        <div className="ov-kpi-card">
          <div className="ov-kpi-top">
            <span>APPROVED MEMBERS</span>
            <span className="ov-kpi-icon ok" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" />
                <polyline points="22 4 12 14.01 9 11.01" />
              </svg>
            </span>
          </div>
          <div className="ov-kpi-val-row">
            <span className="ov-kpi-val">{stats.approved}</span>
            <span className="ov-badge-soft">Verified</span>
          </div>
          <div className="ov-kpi-sub">Full SmartCar access granted</div>
        </div>

        <div className="ov-kpi-card">
          <div className="ov-kpi-top">
            <span>APPROVAL RATE</span>
            <span className="ov-kpi-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" />
                <polyline points="9 12 11 14 15 10" />
              </svg>
            </span>
          </div>
          <div className="ov-kpi-val-row">
            <span className="ov-kpi-val">{stats.approvalRate}%</span>
            <span className="ov-badge-muted">{stats.declined} declined</span>
          </div>
          <div className="ov-kpi-sub">Zero Stranger Guarantee active</div>
        </div>
      </div>

      <div className="ov-main-grid">
        <div className="ov-left-col">
          <div className="ov-card">
            <div className="ov-card-head">
              <div>
                <h2>Carpool Volume &amp; Campus Rhythms</h2>
                <p>Peak times: 7–9 AM morning commuter flow, 4–7 PM campus returns</p>
              </div>
              <div className="ov-seg">
                {(['Day', 'Week', 'Month', 'Term'] as const).map((t) => (
                  <button
                    key={t}
                    type="button"
                    className={timeframe === t ? 'active' : ''}
                    onClick={() => setTimeframe(t)}
                  >
                    {t}
                  </button>
                ))}
              </div>
            </div>
            <div className="ov-chart-wrap">
              <svg viewBox="0 0 600 180" className="ov-svg">
                <defs>
                  <linearGradient id="kcArea" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#3a3fe5" stopOpacity="0.24" />
                    <stop offset="100%" stopColor="#3a3fe5" stopOpacity="0.01" />
                  </linearGradient>
                </defs>
                <rect x="75" y="15" width="110" height="145" rx="12" fill="#f0ecf4" opacity="0.7" />
                <rect x="340" y="15" width="140" height="145" rx="12" fill="#f0ecf4" opacity="0.7" />
                <path
                  d="M 20 150 C 80 140, 100 35, 130 35 C 165 35, 195 120, 260 115 C 320 110, 365 25, 410 25 C 460 25, 510 130, 580 145 L 580 160 L 20 160 Z"
                  fill="url(#kcArea)"
                />
                <path
                  d="M 20 150 C 80 140, 100 35, 130 35 C 165 35, 195 120, 260 115 C 320 110, 365 25, 410 25 C 460 25, 510 130, 580 145"
                  fill="none"
                  stroke="#3a3fe5"
                  strokeWidth="3"
                />
                <text x="130" y="25" textAnchor="middle" fontSize="10" fill="#3a3fe5" fontWeight="700">
                  AM PEAK
                </text>
                <text x="410" y="16" textAnchor="middle" fontSize="10" fill="#3a3fe5" fontWeight="700">
                  PM COMMUTE
                </text>
              </svg>
            </div>
          </div>

          <div className="ov-card">
            <div className="ov-card-head">
              <h2>Campus Geofences &amp; UIZ Hubs</h2>
              <span className="ov-badge-soft">4 Monitored Zones</span>
            </div>
            <div className="ov-hubs-grid">
              {[
                { name: 'Faculté des Sciences', sub: 'Campus Dakhla', status: 'Normal (2m wait)' },
                { name: 'ENSA Agadir', sub: 'Complexe Universitaire', status: 'Active (4m wait)' },
                { name: 'ENCG Agadir', sub: 'Hay Salam Hub', status: 'Smooth (1m wait)' },
                { name: 'Faculté de Médecine', sub: 'CHU Agadir Loop', status: 'Low (3m wait)' },
              ].map((hub) => (
                <div key={hub.name} className="ov-hub-card">
                  <strong>{hub.name}</strong>
                  <small>{hub.sub}</small>
                  <span className="ov-hub-status">{hub.status}</span>
                </div>
              ))}
            </div>
          </div>
        </div>

        <div className="ov-right-col">
          <div className="ov-card">
            <div className="ov-card-head">
              <h2>Urgent ID Review</h2>
              <span className="ov-badge-danger">{stats.pendingList.length} Queue</span>
            </div>
            <p className="ov-card-desc">
              Review student &amp; staff IDs to unlock SmartCar access.
            </p>
            <div className="ov-urgent-list">
              {stats.pendingList.slice(0, 3).map((item) => (
                <div key={item.firebaseUid} className="ov-urgent-item">
                  <div className="ov-urgent-top">
                    <div className="ov-mini-avatar">{initials(item.fullName)}</div>
                    <div className="ov-urgent-info">
                      <strong>{item.fullName}</strong>
                      <small>{item.universityEmail || item.email}</small>
                    </div>
                  </div>
                  <div className="ov-urgent-meta">
                    <span>{item.faculty || item.university}</span>
                  </div>
                  <div className="ov-urgent-actions">
                    <button
                      type="button"
                      className="ov-btn-approve-sm"
                      disabled={loading}
                      onClick={() => quickApprove(item.firebaseUid)}
                    >
                      Approve ID
                    </button>
                    <Link to="/verification" className="ov-btn-inspect-sm">
                      Inspect
                    </Link>
                  </div>
                </div>
              ))}
              {stats.pendingList.length === 0 && (
                <p className="ov-empty">No pending ID reviews in the queue.</p>
              )}
            </div>
            <Link to="/verification" className="ov-queue-link">
              View All {stats.pendingList.length} in Verification Queue
            </Link>
          </div>
        </div>
      </div>

      <div className="ov-card">
        <div className="ov-card-head">
          <div>
            <h2>Live Verification &amp; Audit Feed</h2>
            <p>Real-time records synced from MySQL</p>
          </div>
          <Link to="/verification" className="ov-btn-outline">
            Open Full Queue
          </Link>
        </div>
        <div className="ov-table-wrap">
          <table className="ov-table">
            <thead>
              <tr>
                <th>MEMBER</th>
                <th>UNIVERSITY &amp; FACULTY</th>
                <th>TYPE</th>
                <th>EDU EMAIL</th>
                <th>SUBMITTED</th>
                <th>STATUS</th>
              </tr>
            </thead>
            <tbody>
              {requests.slice(0, 8).map((r) => (
                <tr key={`${r.firebaseUid}-${r.id || r.submittedAt}`}>
                  <td>
                    <strong>{r.fullName}</strong>
                    <div className="ov-sub-cell">{r.email}</div>
                  </td>
                  <td>
                    <div>{r.university}</div>
                    <div className="ov-sub-cell">{r.faculty || '-'}</div>
                  </td>
                  <td>{r.accountType === 'staff' ? 'Staff' : 'Student'}</td>
                  <td>{r.universityEmail || '-'}</td>
                  <td>{r.submittedAt ? new Date(r.submittedAt).toLocaleDateString() : '-'}</td>
                  <td>
                    <span className={`ov-status-pill status-${r.status}`}>{r.status}</span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
