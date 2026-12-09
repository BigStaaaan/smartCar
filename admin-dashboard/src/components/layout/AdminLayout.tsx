import { useEffect, useState } from 'react';
import { getAuth } from 'firebase/auth';
import type { ReactNode } from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import { signOutAdmin } from '../../services/auth.service';
import { SmartCarLogo } from './SmartCarLogo';
import './layout.css';

interface NavItem {
  to: string;
  label: string;
  icon: ReactNode;
}

interface NavGroup {
  section: string;
  items: NavItem[];
}

const NAV_GROUPS: NavGroup[] = [
  {
    section: 'CORE',
    items: [
      {
        to: '/overview',
        label: 'Overview',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <rect x="3" y="3" width="7" height="7" rx="1.5" />
            <rect x="14" y="3" width="7" height="7" rx="1.5" />
            <rect x="3" y="14" width="7" height="7" rx="1.5" />
            <rect x="14" y="14" width="7" height="7" rx="1.5" />
          </svg>
        ),
      },
    ],
  },
  {
    section: 'VERIFICATION & USERS',
    items: [
      {
        to: '/verification',
        label: 'ID Verification',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <rect x="3" y="5" width="18" height="14" rx="2" />
            <circle cx="9" cy="11.5" r="2" />
            <path d="M6.5 16a3 3 0 0 1 5 0" />
            <path d="M14.5 10h3.5M14.5 14h3.5" />
          </svg>
        ),
      },
      {
        to: '/users',
        label: 'User Management',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
            <circle cx="9" cy="7" r="4" />
            <path d="M22 21v-2a4 4 0 0 0-3-3.87" />
            <path d="M16 3.13a4 4 0 0 1 0 7.75" />
          </svg>
        ),
      },
      {
        to: '/vehicles',
        label: 'Vehicle Management',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <path d="M5 17h14v-5l-2-5H7l-2 5v5Z" />
            <circle cx="7.5" cy="17.5" r="1.5" />
            <circle cx="16.5" cy="17.5" r="1.5" />
            <path d="M6.5 12h11" />
          </svg>
        ),
      },
    ],
  },
  {
    section: 'OPERATIONS',
    items: [
      {
        to: '/trips',
        label: 'Trip Management',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <circle cx="6" cy="6" r="3" />
            <circle cx="18" cy="18" r="3" />
            <path d="M8.6 7.4 15.4 16.6" />
          </svg>
        ),
      },
    ],
  },
  {
    section: 'SYSTEM',
    items: [
      {
        to: '/universities',
        label: 'Universities',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <path d="M22 10v6M2 10l10-5 10 5-10 5z" />
            <path d="M6 12v5c3 3 9 3 12 0v-5" />
          </svg>
        ),
      },
      {
        to: '/activity-logs',
        label: 'Activity Logs',
        icon: (
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <path d="M12 8v4l3 3" />
            <circle cx="12" cy="12" r="9" />
          </svg>
        ),
      },
    ],
  },
];

export default function AdminLayout() {
  const [navigationOpen, setNavigationOpen] = useState(false);
  const adminEmail = getAuth().currentUser?.email;

  useEffect(() => {
    if (!navigationOpen) return;
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key === 'Escape') setNavigationOpen(false);
    }
    window.addEventListener('keydown', closeOnEscape);
    return () => window.removeEventListener('keydown', closeOnEscape);
  }, [navigationOpen]);

  return (
    <div className="admin-shell">
      <aside
        className={`admin-sidebar${navigationOpen ? ' is-open' : ''}`}
        id="admin-navigation"
        aria-label="SmartCar administration"
      >
        <div className="admin-sidebar-header">
          <SmartCarLogo />
        </div>

        <nav className="admin-nav" aria-label="Administration">
          {NAV_GROUPS.map((group) => (
            <div key={group.section} className="admin-nav-group">
              <div className="admin-nav-section">{group.section}</div>
              <div className="admin-nav-list">
                {group.items.map((item) => (
                  <NavLink
                    key={item.to}
                    to={item.to}
                    title={item.label}
                    className={({ isActive }) =>
                      isActive ? 'admin-nav-link admin-nav-active' : 'admin-nav-link'
                    }
                    onClick={() => setNavigationOpen(false)}
                  >
                    <span className="admin-nav-icon" aria-hidden="true">
                      {item.icon}
                    </span>
                    <span className="admin-nav-label">{item.label}</span>
                  </NavLink>
                ))}
              </div>
            </div>
          ))}
        </nav>

        <div className="admin-sidebar-footer">
          <button type="button" className="signout" onClick={() => signOutAdmin()}>
            <svg
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.9"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="signout-icon"
              aria-hidden="true"
            >
              <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4" />
              <polyline points="16 17 21 12 16 7" />
              <line x1="21" y1="12" x2="9" y2="12" />
            </svg>
            <span className="signout-label">Sign out</span>
          </button>
        </div>
      </aside>

      {navigationOpen && (
        <button
          type="button"
          className="admin-nav-scrim"
          aria-label="Close navigation"
          onClick={() => setNavigationOpen(false)}
        />
      )}

      <main className="admin-main">
        <header className="admin-topbar">
          <button
            type="button"
            className="admin-mobile-toggle"
            aria-label={navigationOpen ? 'Close navigation' : 'Open navigation'}
            aria-controls="admin-navigation"
            aria-expanded={navigationOpen}
            onClick={() => setNavigationOpen((open) => !open)}
          >
            <svg
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.8"
              strokeLinecap="round"
              aria-hidden="true"
            >
              {navigationOpen ? <path d="m6 6 12 12M18 6 6 18" /> : <path d="M4 7h16M4 12h16M4 17h16" />}
            </svg>
          </button>
          <div className="admin-topbar-scope">
            <strong>SmartCar</strong>
            <span>Campus network</span>
          </div>
          <div className="admin-topbar-account">
            {adminEmail ? (
              <>
                <span className="admin-account-mark" aria-hidden="true">
                  {adminEmail.slice(0, 1).toUpperCase()}
                </span>
                <span className="admin-account-email">{adminEmail}</span>
              </>
            ) : (
              <span className="admin-account-email">Admin session</span>
            )}
          </div>
        </header>
        <div id="admin-main-content">
          <Outlet />
        </div>
      </main>
    </div>
  );
}
