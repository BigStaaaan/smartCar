interface SmartCarLogoProps {
  compact?: boolean;
}

export function SmartCarLogo({ compact = false }: SmartCarLogoProps) {
  return (
    <div className="admin-brand">
      <div className="brand-icon-wrap" aria-hidden="true">
        <svg viewBox="0 0 128 128" fill="none" className="brand-svg">
          <path
            d="M64 12C40.804 12 22 30.804 22 54C22 79.5 52.5 106.2 61.2 113.6C62.8 115 65.2 115 66.8 113.6C75.5 106.2 106 79.5 106 54C106 30.804 87.196 12 64 12Z"
            fill="#C78BC8"
          />
          <path
            d="M40 58L45.5 43.5C46.7 40.2 49.8 38 53.3 38H74.7C78.2 38 81.3 40.2 82.5 43.5L88 58V67C88 68.7 86.7 70 85 70H81C79.3 70 78 68.7 78 67V65H50V67C50 68.7 48.7 70 47 70H43C41.3 70 40 68.7 40 67V58Z"
            fill="#FFFFFF"
          />
          <path d="M48 52L51.2 43.5H76.8L80 52H48Z" fill="#6F4A70" />
          <path
            d="M44 79C53 84 75 84 84 79"
            stroke="#E4A9DD"
            strokeWidth="4"
            strokeLinecap="round"
          />
        </svg>
      </div>
      {!compact && (
        <div className="brand-text-group">
          <div className="brand-title-row">
            <span className="brand-name">
              Smart<span className="brand-name-accent">Car</span>
            </span>
            <span className="brand-admin-pill">Admin</span>
          </div>
          <span className="brand-subtitle">Campus Transit HQ</span>
        </div>
      )}
    </div>
  );
}
