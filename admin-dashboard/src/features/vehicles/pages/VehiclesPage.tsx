import { useEffect, useState } from 'react';
import { api } from '../../../services/api';
import '../../../styles/admin-pages.css';

type VehicleRow = {
  id: string;
  make: string;
  model: string;
  color: string;
  year: number | null;
  registrationNumber: string;
  passengerCapacity: number;
  verificationStatus: 'PENDING' | 'APPROVED' | 'REJECTED';
  rejectionReason: string | null;
  owner: { fullName: string; email: string } | null;
};

export default function VehiclesPage() {
  const [vehicles, setVehicles] = useState<VehicleRow[]>([]);
  const [statusFilter, setStatusFilter] = useState('ALL');
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(false);
  const [toast, setToast] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  async function loadVehicles() {
    setLoading(true);
    try {
      const res = await api.get('/admin/vehicles', {
        params: { status: statusFilter, search: search.trim() || undefined },
      });
      setVehicles((res.data.vehicles as VehicleRow[]) ?? []);
    } catch {
      setToast({ type: 'err', text: 'Unable to load vehicles.' });
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadVehicles();
  }, [statusFilter]);

  async function decide(vehicle: VehicleRow, decision: 'APPROVED' | 'REJECTED') {
    let reason = '';
    if (decision === 'REJECTED') {
      reason = window.prompt(`Rejection reason for ${vehicle.make} ${vehicle.model}:`) || '';
      if (!reason.trim()) return;
    } else if (!window.confirm(`Approve vehicle ${vehicle.registrationNumber}?`)) {
      return;
    }

    setLoading(true);
    setToast(null);
    try {
      await api.post(`/admin/vehicles/${vehicle.id}/decision`, { decision, reason });
      setToast({ type: 'ok', text: `Vehicle ${vehicle.registrationNumber} marked ${decision}.` });
      await loadVehicles();
    } catch {
      setToast({ type: 'err', text: 'Unable to update vehicle.' });
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="adm-page">
      <div className="adm-head">
        <div>
          <span className="adm-pill">Fleet Compliance</span>
          <h1>Vehicle Management</h1>
          <p>Review driver vehicles. Only approved vehicles can publish trips.</p>
        </div>
        <button type="button" className="adm-btn primary" onClick={loadVehicles} disabled={loading}>
          ↻ Refresh
        </button>
      </div>

      <div className="adm-toolbar">
        <div className="adm-filters">
          {['ALL', 'PENDING', 'APPROVED', 'REJECTED'].map((st) => (
            <button
              key={st}
              type="button"
              className={`adm-tab ${statusFilter === st ? 'active' : ''}`}
              onClick={() => setStatusFilter(st)}
            >
              {st}
            </button>
          ))}
        </div>
        <div className="adm-form-row">
          <input
            className="adm-input"
            placeholder="Search plate, make, owner..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && loadVehicles()}
          />
          <button type="button" className="adm-btn neutral" onClick={loadVehicles}>
            Search
          </button>
        </div>
      </div>

      {toast && <div className={`adm-toast ${toast.type}`}>{toast.text}</div>}

      <div className="adm-card">
        <div className="adm-table-wrap">
          <table className="adm-table">
            <thead>
              <tr>
                <th>Vehicle</th>
                <th>Registration</th>
                <th>Owner</th>
                <th>Seats</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {vehicles.map((v) => (
                <tr key={v.id}>
                  <td>
                    <strong>{v.make} {v.model}</strong>
                    <div className="adm-sub">{v.color} • {v.year || '-'}</div>
                  </td>
                  <td>{v.registrationNumber}</td>
                  <td>
                    <div>{v.owner?.fullName || '-'}</div>
                    <div className="adm-sub">{v.owner?.email || ''}</div>
                  </td>
                  <td>{v.passengerCapacity}</td>
                  <td>
                    <span
                      className={`adm-badge ${
                        v.verificationStatus === 'APPROVED'
                          ? 'ok'
                          : v.verificationStatus === 'REJECTED'
                          ? 'err'
                          : 'warn'
                      }`}
                    >
                      {v.verificationStatus}
                    </span>
                    {v.rejectionReason && <div className="adm-sub">{v.rejectionReason}</div>}
                  </td>
                  <td>
                    <div className="adm-actions">
                      <button
                        type="button"
                        className="adm-btn primary"
                        disabled={loading || v.verificationStatus === 'APPROVED'}
                        onClick={() => decide(v, 'APPROVED')}
                      >
                        Approve
                      </button>
                      <button
                        type="button"
                        className="adm-btn danger"
                        disabled={loading}
                        onClick={() => decide(v, 'REJECTED')}
                      >
                        Reject
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {!loading && vehicles.length === 0 && <p className="adm-empty">No vehicles found.</p>}
        </div>
      </div>
    </div>
  );
}
