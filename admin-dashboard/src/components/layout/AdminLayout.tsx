import { NavLink, Outlet } from 'react-router-dom';
import { signOutAdmin } from '../../services/auth.service';
import './layout.css';

export default function AdminLayout() {
  return (
    <div className="admin-shell">
      <aside className="admin-sidebar">
        <div className="admin-brand">
          <span className="brand-mark" aria-hidden="true">S</span>
          <span>SmartCar</span>
        </div>
        <nav className="admin-nav" aria-label="Administration">
          <NavLink
            to="/overview"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            Overview
          </NavLink>
          <NavLink
            to="/verification"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            ID Verification
          </NavLink>
          <NavLink
            to="/users"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            User Management
          </NavLink>
          <NavLink
            to="/vehicles"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            Vehicle Management
          </NavLink>
          <NavLink
            to="/trips"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            Trip Management
          </NavLink>
          <NavLink
            to="/universities"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            Universities
          </NavLink>
          <NavLink
            to="/activity-logs"
            className={({ isActive }) => (isActive ? 'admin-nav-active' : '')}
          >
            Activity Logs
          </NavLink>
        </nav>
        <button className="signout" onClick={() => signOutAdmin()}>
          Sign out
        </button>
      </aside>
      <main className="admin-main">
        <header className="admin-topbar">
          <h1>University verification</h1>
        </header>
        <Outlet />
      </main>
    </div>
  );
}
