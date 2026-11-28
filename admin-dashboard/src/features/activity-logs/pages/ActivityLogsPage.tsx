import { useEffect, useState } from 'react';
import { api } from '../../../services/api';
import '../../../styles/admin-pages.css';

type LogRow = {
  id: string;
  firebaseUid: string;
  action: string;
  actorUid: string | null;
  reason: string | null;
  createdAt: string;
};

export default function ActivityLogsPage() {
  const [logs, setLogs] = useState<LogRow[]>([]);
  const [loading, setLoading] = useState(false);

  async function loadLogs() {
    setLoading(true);
    try {
      const res = await api.get('/admin/activity-logs', { params: { limit: 150 } });
      setLogs((res.data.logs as LogRow[]) ?? []);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadLogs();
  }, []);

  return (
    <div className="adm-page">
      <div className="adm-head">
        <div>
          <span className="adm-pill">Audit Trail</span>
          <h1>Activity Logs</h1>
          <p>Append-only administrative and verification audit history from MySQL.</p>
        </div>
        <button type="button" className="adm-btn primary" onClick={loadLogs} disabled={loading}>
          ↻ Refresh
        </button>
      </div>

      <div className="adm-card">
        <div className="adm-table-wrap">
          <table className="adm-table">
            <thead>
              <tr>
                <th>Action</th>
                <th>Target UID</th>
                <th>Actor UID</th>
                <th>Details / Reason</th>
                <th>Timestamp</th>
              </tr>
            </thead>
            <tbody>
              {logs.map((l) => (
                <tr key={l.id}>
                  <td>
                    <span
                      className={`adm-badge ${
                        l.action === 'APPROVED'
                          ? 'ok'
                          : l.action === 'REJECTED'
                          ? 'err'
                          : 'info'
                      }`}
                    >
                      {l.action}
                    </span>
                  </td>
                  <td><code>{l.firebaseUid}</code></td>
                  <td><code>{l.actorUid || '-'}</code></td>
                  <td>{l.reason || '-'}</td>
                  <td>{new Date(l.createdAt).toLocaleString()}</td>
                </tr>
              ))}
            </tbody>
          </table>
          {!loading && logs.length === 0 && <p className="adm-empty">No activity logs recorded.</p>}
        </div>
      </div>
    </div>
  );
}
