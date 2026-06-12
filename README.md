# FoodPulse Consumer Intelligence | End-to-End Behavioral Analysis

**SQLite · Python · Power BI · NLP Sentiment Analysis**

---

## Executive Snapshot (3-Minute Read)

**Business Context**
FoodPulse leadership identified a gap between marketing impressions and actual order conversions. Despite strong top-funnel engagement across all four channels, revenue growth was not keeping pace with campaign investment. This analysis was commissioned to diagnose where customers were dropping off, why sentiment was declining on specific restaurants, and which restaurants were silently underperforming — before these issues became visible in revenue reports.

### Dashboard Walkthrough

> 📊 Open `FoodPulse_Dashboard.html` in any browser for the full 5-page interactive dashboard.

---

## Key Findings

- **67.8% of all drop-offs occur at Checkout** — the business has a bottom-funnel problem, not a traffic problem
- **Browse → Add to Cart conversion is near 100%**, but Checkout completion collapses sharply
- **Combined negative sentiment is ~24.8%** — nearly 1 in 4 customers are dissatisfied
- **Unmet Expectations is the #1 complaint at 31%** of negative reviews — a menu description and photo accuracy gap, not a food quality problem
- **Q1 engagement is 62% higher than Q4** across all content types — a seasonal strategy problem

**Why This Matters**
A food delivery platform can appear healthy on top-line impressions while hiding structural problems underneath. This analysis joins three data sources — order journey behavior, review language, and marketing engagement data — to surface the hidden signals that aggregate dashboards miss.

---

## Actionable Recommendations

- **Audit and simplify checkout UX** — add saved payment methods, address autofill, and clear delivery slot selection to reduce the 67.8% checkout drop
- **Rewrite restaurant listings** for restaurants with high "Unmet Expectations" complaints — add accurate portion photos and realistic descriptions
- **Reverse-engineer Q1 campaign strategy** and replicate in Q3/Q4 to recover the seasonal engagement decay
- **Monitor Mixed Negative segment** — customers who rate 4 stars but write negative text are a hidden churn risk that star ratings alone would miss

> *Note: This project uses a simulated dataset. Figures should be interpreted directionally.*

---

## 📌 Project Overview

This project delivers an end-to-end consumer behavior analysis for **FoodPulse**, a fictional food delivery platform (Zomato/Swiggy style), using SQLite, Python, and Power BI.

**The business question:** *"How can FoodPulse leverage consumer order data to identify conversion bottlenecks, improve sentiment, and optimise restaurant and marketing strategy?"*

As the analyst on this project, the focus was on three goals — diagnosing funnel drop-off, understanding what drives negative sentiment, and building a composite restaurant health framework that no single metric could produce alone.

---

## 📊 Key Metrics

| Metric | Value |
|---|---|
| Unique Visitors | 2,587 |
| Total Orders Placed | 1,216 |
| Overall Conversion Rate | 47.0% |
| Average Review Rating | 3.62 / 5.0 |
| % Positive Sentiment | 61.8% |
| Combined Negative Sentiment | 24.8% |
| Checkout Drop-off Rate | 67.8% of all drops |
| Top Complaint Theme | Unmet Expectations (31%) |

---

## 📁 Repository Structure

```
FoodPulse-Consumer-Intelligence/
│
├── 01_Data_Validation.sql           # Audit checks on all 3 raw tables
├── 02_Cleaning_Transformation.sql   # Fixes + physical cleaned tables
├── 03_Sentiment_Analysis.ipynb      # VADER NLP + theme extraction + scorecard
│
├── generate_datasets.py             # Script to regenerate all 3 raw datasets
├── run_analysis.py                  # Full analysis pipeline + all chart exports
├── FoodPulse_Dashboard.html         # Interactive 5-page dashboard (open in browser)
│
├── order_journey_raw.csv            # Raw funnel data (15,244 rows)
├── customer_reviews_raw.csv         # Raw reviews (1,400 rows)
├── engagement_data_raw.csv          # Raw marketing data (4,800 rows)
│
├── customer_reviews_sentiment.csv   # Enriched with VADER scores & categories
├── negative_reviews_issues.csv      # Filtered negative reviews with theme flags
│
├── datasetbak/                      # Backup copies of raw CSVs
└── images/                          # All exported chart PNGs
```

---

## 🔍 Conversion Funnel

| Stage | Sessions | Drop-off |
|---|---|---|
| Browse | 4,200 | — |
| Add to Cart | 4,200 | 0.0% |
| Checkout | 3,774 | 10.1% |
| Order Placed | 1,216 | **67.8% ⚠️** |

**Implication:** The awareness and interest problem is solved. The checkout completion problem is not. Improving Checkout completion by even 10 percentage points generates ~380 additional orders per cycle.

---

## 📣 Marketing Performance

- **Total reach:** 49.9M impressions, 7.6M clicks across all campaigns
- **CTR is consistent across all four content types:** Push Notification (19.8%), Social Media (19.2%), Email (18.9%), In-App Banner (19.5%)
- **No single channel outperforms others** — channel mix is not the problem
- **Engagement decays Q1 → Q4** uniformly — Q1 generates 62% more clicks than Q4

**Implication:** The seasonal decay affects all channels equally — it is a campaign strategy problem, not a channel mix problem. Q1 strategy must be audited and replicated.

---

## 💬 Customer Sentiment

| Category | Count | % |
|---|---|---|
| Positive | 865 | 61.8% |
| Negative | 266 | 19.0% |
| Neutral | 109 | 7.8% |
| Mixed Negative | 81 | 5.8% |
| Mixed Positive | 79 | 5.6% |

- **Combined negative signal: 24.8%** — nearly 1 in 4 customers dissatisfied
- **Unmet Expectations = #1 complaint at 31%** of negative reviews
- **Delivery Issues: 24%** | Pricing Concerns: 21% | Food Quality: 14% | Portion Size: 10%
- **Dissatisfaction is not demographic** — no age segment significantly differs in ratings

---

## 🏆 Restaurant Health Scorecard

Built a composite score across Conversion Rate, Average Rating, and % Positive Sentiment — because no single metric fully captures restaurant health.

| Status | Restaurants |
|---|---|
| 🟢 Healthy | Dessert Den, The Taco Spot, Green Bowl, Pizza Palace, Wok & Roll, Sandwich Studio, Biryani Box, Spice Garden, Noodle House |
| 🟡 Needs Attention | Kebab King, Burger Bliss |
| 🔴 At Risk | Sushi Zen |

---

## 🧠 Key Analytical Decisions

*The judgement calls that shaped this analysis — not just what was done, but why.*

- **Negative review theme extraction grounded in word frequency** — Filtered 347 negative reviews and ran word frequency analysis to identify dominant complaint vocabulary before building keyword categories. Categories are data-driven (`expected`, `description`, `different` appearing frequently → "Unmet Expectations") — not assumed.

- **VADER + Star Rating hybrid sentiment** — Pure VADER scored "The quality is top-notch" as 0.0000 in certain contexts. Hybrid categorisation adds star rating context, producing five categories including Mixed types that pure NLP misses.

- **Composite Restaurant Health Score** — No single metric fully captures restaurant risk. Thresholds derived from actual data distribution — not arbitrary cutoffs.

- **Centralised Calendar dimension** — Three fact tables with independent date columns need a shared date dimension for a single Power BI slicer to cross-filter all three simultaneously.

- **Logical duplicate detection over primary key trust** — `JourneyID` guarantees no technical duplicates, not business ones. `ROW_NUMBER()` over CustomerID + Restaurant + VisitDate + Stage found 85 duplicates the PK would have missed.

- **NULL Duration preserved, not imputed** — 100% of NULLs belong to Drop-off rows. Imputing would have invented data that never existed.

- **COLLATE for casing detection** — `SELECT DISTINCT` passed Stage and ContentType as clean. `COLLATE Latin1_General_CS_AS` exposed hidden casing variants respectively.

- **Physical tables over views** — Views re-execute on every access. Physical tables provide a stable, auditable base for both Python and Power BI connections.

---

## 🔍 Data Quality Audit Summary

| Table | Issue | Finding | Action |
|---|---|---|---|
| order_journey_raw | Logical duplicates | 85 (PK-invisible) | Removed via ROW_NUMBER() |
| order_journey_raw | NULL Duration_sec | All Drop-offs | Preserved — intentional |
| order_journey_raw | Stage casing | ~40 lowercase variants | UPPER() + TRIM() |
| customer_reviews_raw | ReviewText whitespace | ~200 rows | TRIM() + REPLACE() |
| engagement_data_raw | ContentType casing | 3 variants per value | Standardised |
| engagement_data_raw | Combined metric column | Impressions-Clicks as "14500-2800" | Split into two integer columns |

| Table | Raw | Cleaned | Change |
|---|---|---|---|
| order_journey_cleaned | 15,244 | 15,159 | −85 logical duplicates |
| customer_reviews_cleaned | 1,400 | 1,400 | Structural cleaning only |
| engagement_data_cleaned | 4,800 | 4,800 | Casing + column split |

---

## 🛠️ Tools Used

- **SQLite / SQL** — Data validation, cleaning, and transformation
- **Python** — NLP sentiment pipeline (VADER + keyword theme extraction), visualisations
- **Power BI** — Interactive 5-page dashboard with DAX measures and composite scoring
- **Libraries:** pandas, numpy, matplotlib, seaborn, vaderSentiment

---

## 🚀 How to Run This Project

```bash
# 1. Clone the repo
git clone https://github.com/YOUR_USERNAME/FoodPulse-Consumer-Intelligence.git
cd FoodPulse-Consumer-Intelligence

# 2. Install dependencies
pip install pandas numpy matplotlib seaborn vaderSentiment

# 3. Generate raw datasets
python generate_datasets.py

# 4. Run full analysis + export charts
python run_analysis.py

# 5. Open the dashboard
open FoodPulse_Dashboard.html   # or double-click the file

# 6. (Optional) Run the Jupyter notebook
jupyter notebook 03_Sentiment_Analysis.ipynb
```

---

## ⚠️ Assumptions & Caveats

- Dataset is simulated — all figures should be interpreted directionally
- Product Health Score uses equal weighting across three metrics — real-world scoring would apply business-weighted priorities
- VADER lexicon gaps addressed via hybrid categorisation — Mixed categories are estimates, not ground truth
- Incomplete time periods excluded from trend analysis to prevent distorted quarter-over-quarter comparisons

---

## 📬 Contact

This project was developed as part of a portfolio demonstrating end-to-end data analysis capabilities across SQL, Python, and Power BI.

**Data Analyst:** [Your Name]
**LinkedIn:** [Your LinkedIn]
**Email:** [Your Email]

---

*Analysis Period: 2023–2025 | Data Source: Simulated food delivery dataset | Tools: SQLite · Python · Power BI*
