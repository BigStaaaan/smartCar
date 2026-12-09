# Helios Investments – Dashboard UI Design Specification

## 1. Project Overview

Create a modern, premium financial investment dashboard for a platform called **Helios Investments**.

The interface should provide users with an overview of their investment portfolio, market performance, watchlists, and AI-powered investment insights.

The design must closely follow the provided reference image, maintaining its dark aesthetic, glass-like surfaces, rounded cards, subtle purple/pink gradients, and elegant typography.

## 2. Design Style & Visual Identity

- **Design style:** Modern Fintech, Dark Dashboard, Minimalist, Glassmorphism.
- **Overall theme:** Dark luxury interface.
- **Background:** Almost-black background with subtle dark purple atmospheric gradients.
- **Primary accent:** Soft purple and lavender.
- **Secondary accent:** Pink / light magenta.
- **Text:** White and light gray.
- **Positive indicators:** Green.
- **Negative indicators:** Red.

### Color Palette

| Element | Color |
|---|---|
| Main background | `#080709` |
| Dashboard surface | `#29252B` |
| Sidebar background | `#09090B` |
| Card background | `#101012` |
| Secondary card | `#211D23` |
| Primary accent | `#C78BC8` |
| Secondary accent | `#E4A9DD` |
| Primary text | `#FFFFFF` |
| Secondary text | `#A5A0A7` |
| Positive green | `#36C98B` |
| Negative red | `#F06474` |
| Borders | `rgba(255,255,255,0.10)` |

## 3. Main Layout Structure

The dashboard uses a large centered container with a two-column layout.

### A. Main Dashboard Container

- Centered horizontally and vertically.
- Large rounded corners (approximately 20px).
- Dark gray/purple surface.
- Subtle border.
- Comfortable internal spacing.
- Desktop-first layout.

### B. Sidebar Navigation

A fixed-width vertical sidebar positioned on the left.

**Top section:**
- Helios Investments logo.
- Brand name in white.

**Navigation menu:**
1. Dashboard
2. Portfolio
3. Analysis
4. Market
5. Community

**Bottom section:**
- Settings
- Support

**Sidebar styling:**
- Almost-black background.
- Rounded corners.
- White navigation icons.
- White/light-gray labels.
- Active navigation item highlighted with a horizontal purple gradient.
- Smooth hover transitions.
- Icons positioned before each navigation label.

## 4. Dashboard Header

The main content area starts with a header.

### Left Side
- Greeting: "Welcome, Nadia"
- Subtitle: "Here's your investment portfolio overview"

The user's name should have a soft pink/purple accent.

### Right Side
- Notification icon button.
- Settings icon button.
- Circular user avatar.
- User name: Nadia Rachel.
- Email: rachel_helios@gmail.com.

### Secondary Navigation

Below the header, display three pill-shaped navigation buttons:

- Market
- Wallet
- Tools

The active button should use a purple/pink gradient background.

### AI Search Bar

On the right side of the secondary navigation:

- Rounded search/input field.
- Microphone icon.
- Placeholder: "Ask helios.ai anything".
- Dark background.
- Full pill-shaped design.

## 5. Main Dashboard Content

The content area is organized into three columns.

### Column 1 – Total Holdings

A financial summary card.

**Content:**
- Title: Total Holding.
- Time filter dropdown: 6M.
- Dropdown arrow icon.
- Large portfolio balance: `$12,304.11`.

**Design:**
- Dark purple gradient background.
- Rounded corners.
- Large bold white balance.
- Compact card layout.

### Column 1 – AI Investment Insights

A promotional card positioned below Total Holdings.

**Content:**
- Heading: Decisions Powered by Data.
- Description: Move beyond guesswork with AI-driven investment insights tailored to your strategy.
- CTA button: Explore AI Insights.

**Design:**
- Dark background.
- Decorative purple/pink radial gradient near the bottom.
- Centered text.
- Purple gradient CTA button.
- Rounded corners.

### Column 2 – Watchlist

A card displaying tracked financial assets.

**Header:**
- Title: Watchlist.

**Filter buttons:**
- Most Viewed (active).
- Gain.
- Lose.

**Watchlist assets:**

| Asset | Symbol | Price | Change |
|---|---|---:|---:|
| Spotify | NYSE: SPOT | $1,770.3 | +16.31% |
| Amazon | NYSE: AMZN | $10,280.8 | +8.11% |
| Microsoft | NYSE: MSFT | $8,510.2 | +4.89% |
| NVIDIA | NYSE: NVDA | $2,110.2 | +2.12% |

Each asset row includes:
- Company logo/icon.
- Company name.
- Stock exchange and ticker.
- Current price aligned to the right.
- Percentage change in green.
- Subtle horizontal divider.

### Column 3 – My Portfolio

A card displaying the user's individual stock holdings.

**Header:**
- Title: My Portfolio.
- See all button.
- External navigation arrow icon.

**Portfolio grid:**

Display four compact asset cards in a 2-column grid.

| Asset | Amount | Change | Units |
|---|---:|---:|---:|
| AAPL | $1,721.3 | +12.31 (0.7%) | 104 |
| AMZN | $1,721.3 | +12.31 (0.7%) | 12 |
| MSFT | $1,721.3 | +12.31 (0.7%) | 41 |
| NVDA | $1,721.3 | +12.31 (0.7%) | 16 |

Each mini-card includes:
- Stock/company icon.
- Investment value.
- Green positive percentage.
- Stock ticker.
- Number of units.

**Design:**
- Dark card backgrounds.
- Thin subtle borders.
- Rounded corners.
- Compact typography.
- Consistent spacing.

## 6. Portfolio Performance Chart

A large chart card positioned below the three-column section.

### Header
- Title: Portfolio Performance.
- Time filters:
  - 1D
  - 1W
  - 1M
  - 6M
  - 1Y

The selected filter uses a purple/pink gradient.

### Chart Requirements

Create a responsive area chart showing portfolio performance over time.

**Chart characteristics:**
- Smooth curved line.
- Soft purple/pink line color.
- Translucent gradient area below the line.
- Dark transparent chart background.
- Horizontal grid lines.
- Minimal axis labels.
- Month labels from Jan to Dec.
- Y-axis values ranging approximately from 10k to 200k.

### Interactive Tooltip

When hovering over a chart point:
- Display the selected date.
- Display portfolio value.
- Display percentage indicator.
- Highlight the selected point with a pink circular marker.
- Display a vertical dashed line connecting the marker to the bottom axis.

Use a charting library such as Recharts.

## 7. UI Components & Interactions

Implement the following interactions:

- Sidebar navigation with active states.
- Notification and settings buttons.
- Market, Wallet, and Tools navigation.
- AI search input.
- Total holdings time filter.
- Watchlist filters (Most Viewed, Gain, Lose).
- Portfolio See All navigation.
- Portfolio chart time filters.
- Interactive chart tooltip.
- Hover effects on cards and buttons.

All interactive elements should have appropriate hover, active, and focus states.

## 8. Typography

Use a clean, modern sans-serif font.

Recommended fonts:
- Inter
- Manrope
- Plus Jakarta Sans

Typography hierarchy:
- Dashboard greeting: 26–28px.
- Card headings: 15–17px.
- Main balance: 28–32px.
- Stock names: 13–14px.
- Secondary information: 11–12px.

Use regular font weights for secondary information and semibold/bold for important financial values.

## 9. Spacing & Border Radius

- Main container: 20px radius.
- Sidebar: 18px radius.
- Main cards: 16–18px radius.
- Mini portfolio cards: 16px radius.
- Buttons: 25px or fully rounded.
- Consistent internal padding: 16–20px.
- Small gaps between related components.
- Larger gaps between major dashboard sections.

## 10. Responsive Design

The dashboard should support:

**Desktop (1200px and above):**
- Full sidebar.
- Three-column dashboard layout.
- Full-width performance chart.

**Tablet (768px–1199px):**
- Compact sidebar.
- Two-column dashboard layout.
- Portfolio card moves below or beside the watchlist.

**Mobile (below 768px):**
- Replace desktop sidebar with a mobile navigation menu.
- Stack dashboard cards vertically.
- Header elements should wrap naturally.
- Portfolio cards remain in a two-column grid when space allows.
- Chart must remain horizontally readable.
- Maintain comfortable spacing and touch targets.

## 11. Recommended React Technology Stack

- React.js
- Vite
- Tailwind CSS or CSS Modules
- Lucide React for icons.
- Recharts for financial charts.
- React Router for page navigation.

### Suggested Component Architecture

```text
src/
├── components/
│   ├── Sidebar.jsx
│   ├── Header.jsx
│   ├── TopNavigation.jsx
│   ├── SearchBar.jsx
│   ├── TotalHoldings.jsx
│   ├── AIInsights.jsx
│   ├── Watchlist.jsx
│   ├── Portfolio.jsx
│   ├── PortfolioCard.jsx
│   └── PerformanceChart.jsx
│
├── pages/
│   └── Dashboard.jsx
│
├── assets/
│   ├── logo.svg
│   └── avatar.png
│
├── styles/
│   └── dashboard.css
│
├── App.jsx
└── main.jsx
```

## 12. Important Implementation Instructions

- Follow the reference image as closely as possible.
- Do not introduce an unrelated design system.
- Avoid generic blue fintech dashboard templates.
- Do not overuse gradients.
- Use purple and pink gradients only for highlighted elements and decorative lighting.
- Preserve the dark, elegant, premium visual identity.
- Maintain the exact hierarchy and approximate proportions of the reference.
- Use reusable React components.
- Use realistic sample financial data.
- Ensure the dashboard is clean, polished, and responsive.
- Avoid excessive shadows, unnecessary animations, and oversized typography.

**Final Objective:** Recreate the Helios Investments dashboard as a polished, responsive React.js interface, closely matching the provided visual reference in layout, colors, proportions, typography, spacing, and component styling.