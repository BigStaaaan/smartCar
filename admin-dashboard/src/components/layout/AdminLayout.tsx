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
