import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { onAuthStateChanged } from 'firebase/auth';
import { getAuth } from 'firebase/auth';
import { useEffect, useState } from 'react';
import LoginPage from '../features/authentication/pages/LoginPage';
import OverviewPage from '../features/dashboard/pages/OverviewPage';
import VerificationPage from '../features/university-verification/pages/VerificationPage';
import UsersPage from '../features/users/pages/UsersPage';
import VehiclesPage from '../features/vehicles/pages/VehiclesPage';
import TripsPage from '../features/trips/pages/TripsPage';
import UniversitiesPage from '../features/settings/pages/UniversitiesPage';
import ActivityLogsPage from '../features/activity-logs/pages/ActivityLogsPage';
import AdminLayout from '../components/layout/AdminLayout';

export default function App() {
  const [ready, setReady] = useState(false);
  const [signedIn, setSignedIn] = useState(false);

  useEffect(() => {
    return onAuthStateChanged(getAuth(), async (user) => {
      if (!user) {
        setSignedIn(false);
        setReady(true);
        return;
      }
      const token = await user.getIdTokenResult(true);
      setSignedIn(token.claims.admin === true || token.claims.role === 'ADMIN');
      setReady(true);
    });
  }, []);

  if (!ready) return <div className="app-loading">Loading</div>;

  return (
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={<LoginPage />} />
        <Route
          path="/"
          element={signedIn ? <AdminLayout /> : <Navigate to="/login" replace />}
        >
          <Route index element={<Navigate to="/overview" replace />} />
          <Route path="overview" element={<OverviewPage />} />
          <Route path="verification" element={<VerificationPage />} />
          <Route path="users" element={<UsersPage />} />
          <Route path="vehicles" element={<VehiclesPage />} />
          <Route path="trips" element={<TripsPage />} />
          <Route path="universities" element={<UniversitiesPage />} />
          <Route path="activity-logs" element={<ActivityLogsPage />} />
        </Route>
      </Routes>
    </BrowserRouter>
  );
}