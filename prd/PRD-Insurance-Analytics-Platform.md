# Product Requirements Document (PRD)
## Insurance Agency Analytics Platform

**Version:** 1.0  
**Date:** December 10, 2025  
**Status:** Draft  
**Owner:** Insurance Agency Analytics Team  

---

## Executive Summary

### Vision
Build a cost-effective, scalable analytics platform that provides comprehensive performance insights for an insurance agency managing 12,000+ policies across Personal, Commercial, and Trucking segments, enabling data-driven decision-making for 200 agents and 20 stakeholders.

### Problem Statement
The agency currently relies on Salesforce native reporting which has the following limitations:
- **Performance Issues**: Slow queries on 500K+ policy records
- **Limited Analytics**: Cannot perform complex time-series analysis, retention cohorts, or policy lifecycle tracking
- **No Versioning**: Unable to track policy changes over time
- **Cost Prohibitive**: Salesforce CRM Analytics costs $16,500+/month for 220 users
- **API Constraints**: Reporting queries consume valuable API limits

### Proposed Solution
Implement a dedicated analytics infrastructure using:
- **Data Warehouse**: PostgreSQL 14+ with TimescaleDB extension for time-series optimization
- **ETL Pipeline**: Python-based daily incremental sync from Salesforce with SCD Type 2 versioning
- **BI Tool**: Metabase (open-source) for visualization and reporting
- **Infrastructure**: Self-hosted on VPS
- **Total Cost**: $25-30/month (99.8% cost reduction vs Salesforce CRM Analytics)

**Key Performance Improvements with TimescaleDB:**
- 5-13x faster time-based queries (period comparisons, trends, retention)
- 9x faster ETL sync (45s → 5s daily)
- 90% storage reduction (40GB → 4GB for 2 years)
- Auto-refreshing continuous aggregates for dashboard KPIs

### Success Metrics
- Query response time < 2 seconds for 95% of reports (improved with TimescaleDB)
- Data freshness: < 24 hours lag from Salesforce
- User adoption: 80% of agents using reports within 3 months
- Salesforce API usage: < 10% of daily limit (< 22,000 calls/day)
- Cost savings: $197,640/year vs Salesforce CRM Analytics
- Database size: < 10GB for 2 years of data with compression (90% savings)
- ETL runtime: < 10 minutes for daily sync (9x improvement)
- Dashboard KPIs: Always fresh via continuous aggregates (auto-refresh)

---

## Business Context

### Current State
- **Salesforce Edition**: Enterprise
- **Policy Volume**: 500,000 total policies, 12,000 policy changes/month
- **Users**: 200 agents + 20 stakeholders
- **Account Types**: Personal (60%), Commercial (30%), Trucking (10%)
- **Data Requirements**: Current year + previous year (2 years minimum)
- **Update Frequency**: Daily sync required

### Stakeholders

| Role | Count | Primary Needs |
|------|-------|--------------|
| **Agents** | 200 | Personal performance dashboards, commission reports, pipeline visibility |
| **Stakeholders** | 20 | Executive dashboards, trend analysis, strategic insights |
| **IT/Admin** | 2-3 | System maintenance, ETL monitoring, user management |
| **Compliance** | 1-2 | Audit trails, policy history, data retention |

### Key Use Cases

#### 1. Agent Performance Tracking
**Actor**: Agent  
**Goal**: Monitor daily/monthly performance and commission earnings  
**Frequency**: Daily  

**Requirements**:
- View personal policy count and premium generated
- Track commission earnings by period
- Compare performance to team averages
- View renewal pipeline (upcoming renewals)
- Access historical performance trends

#### 2. Executive Reporting
**Actor**: Stakeholder (Manager/Executive)  
**Goal**: Monitor agency-wide performance and strategic metrics  
**Frequency**: Weekly/Monthly  

**Requirements**:
- Agency-wide KPIs (policies, premium, renewal rates)
- Period-over-period comparisons (MoM, YoY, QoQ)
- Account type distribution and trends
- Top performer identification
- Commission expense tracking

#### 3. Retention Analysis
**Actor**: Stakeholder (Retention Manager)  
**Goal**: Identify at-risk policies and improve retention rates  
**Frequency**: Weekly  

**Requirements**:
- Overall and segmented retention rates
- Churn analysis (when/why policies lapse)
- Cohort retention tracking
- At-risk policy identification
- Agent retention performance

#### 4. Policy Lifecycle Tracking
**Actor**: Compliance/Operations  
**Goal**: Audit policy changes and track lifecycle events  
**Frequency**: On-demand  

**Requirements**:
- Complete policy change history (versioning)
- Premium adjustment tracking
- Status transition timeline
- Coverage change audit trail
- Time-to-renewal analytics

#### 5. Commission Reporting
**Actor**: Finance/Accounting  
**Goal**: Calculate and verify commission payments  
**Frequency**: Monthly  

**Requirements**:
- Commission by agent, type, period
- Commission rate verification
- Historical commission trends
- Reconciliation with policy data
- Export capabilities for payroll

---

## Functional Requirements

### FR-1: Data Extraction & Sync

#### FR-1.1: Salesforce Integration
**Priority**: P0 (Critical)

- **FR-1.1.1**: Connect to Salesforce via REST API using OAuth authentication
- **FR-1.1.2**: Support both production and sandbox environments
- **FR-1.1.3**: Implement automatic token refresh
- **FR-1.1.4**: Monitor and log API usage to prevent limit breaches

#### FR-1.2: Incremental Sync
**Priority**: P0 (Critical)

- **FR-1.2.1**: Track last successful sync timestamp per object
- **FR-1.2.2**: Query only records modified since last sync using LastModifiedDate
- **FR-1.2.3**: Handle initial full sync for new deployments
- **FR-1.2.4**: Support backfill for specific date ranges

#### FR-1.3: Data Objects
**Priority**: P0 (Critical)

Extract the following Salesforce objects:

**Accounts** (required fields):
- Id, Name, Type (Personal/Commercial/Trucking)
- CreatedDate, LastModifiedDate

**Policies** (custom object - adjust field names):
- Id, Name, AccountId, Status
- Premium, Commission_Rate, Commission_Amount
- Effective_Date, Expiration_Date
- CreatedDate, LastModifiedDate

**Contacts** (optional - Phase 2):
- Id, Name, AccountId, Email, Phone

#### FR-1.4: Bulk API Usage
**Priority**: P1 (High)

- **FR-1.4.1**: Use Bulk API for queries returning >2,000 records
- **FR-1.4.2**: Automatically detect when to use bulk vs standard API
- **FR-1.4.3**: Handle bulk job status polling and result retrieval

#### FR-1.5: Error Handling
**Priority**: P0 (Critical)

- **FR-1.5.1**: Retry failed API calls up to 3 times with exponential backoff
- **FR-1.5.2**: Log all errors with context (timestamp, query, error message)
- **FR-1.5.3**: Send alerts on sync failures
- **FR-1.5.4**: Support manual sync resume from last successful point

### FR-2: Data Transformation

#### FR-2.1: Data Cleansing
**Priority**: P0 (Critical)

- **FR-2.1.1**: Handle null values (replace with defaults or skip)
- **FR-2.1.2**: Validate data types (numeric fields, dates)
- **FR-2.1.3**: Standardize text fields (trim whitespace, normalize case)
- **FR-2.1.4**: Convert Salesforce datetime to database timezone

#### FR-2.2: Business Logic
**Priority**: P1 (High)

- **FR-2.2.1**: Calculate commission amounts if not provided (premium × rate)
- **FR-2.2.2**: Derive account_type from Account relationship
- **FR-2.2.3**: Map Salesforce picklist values to database enums
- **FR-2.2.4**: Compute derived fields (policy_age, days_to_renewal)

#### FR-2.3: Data Enrichment
**Priority**: P2 (Medium)

- **FR-2.3.1**: Add agent name from agent_id lookup
- **FR-2.3.2**: Add account name from account_id lookup
- **FR-2.3.3**: Calculate year-to-date metrics
- **FR-2.3.4**: Flag at-risk policies (expiring within 30 days, premium below average)

### FR-3: Data Loading & Versioning

#### FR-3.1: SCD Type 2 Implementation
**Priority**: P0 (Critical)

- **FR-3.1.1**: Maintain complete history of policy changes
- **FR-3.1.2**: For each policy record, track:
  - `valid_from`: When this version became active
  - `valid_to`: When this version was superseded (9999-12-31 for current)
  - `is_current`: Boolean flag for current version
- **FR-3.1.3**: Trigger new version on changes to: premium, status, commission, coverage
- **FR-3.1.4**: Skip version creation if no meaningful changes detected

#### FR-3.2: Database Schema
**Priority**: P0 (Critical)

**Table: accounts**
```sql
- account_id (PK)
- account_name
- account_type
- created_date
- sf_last_modified
```

**Table: agents**
```sql
- agent_id (PK)
- agent_name
- hire_date
- status
- team
```

**Table: policies_history (TimescaleDB Hypertable)**
```sql
- id (Serial)
- policy_id
- policy_number
- account_id (FK)
- account_name
- account_type
- status
- premium
- commission_rate
- commission_amount
- effective_date
- expiration_date
- created_date
- agent_id
- agent_name
- valid_from (PK with policy_id) -- TimescaleDB partition column
- valid_to
- is_current
- sync_date
- sf_last_modified
```

**TimescaleDB Configuration:**
```sql
-- Enable TimescaleDB extension
CREATE EXTENSION IF NOT EXISTS timescaledb;

-- Convert to hypertable (automatic time-based partitioning)
SELECT create_hypertable(
    'policies_history',
    'valid_from',
    chunk_time_interval => INTERVAL '1 month',
    if_not_exists => TRUE
);

-- Enable compression (90% storage savings)
ALTER TABLE policies_history SET (
    timescaledb.compress,
    timescaledb.compress_segmentby = 'policy_id,account_type',
    timescaledb.compress_orderby = 'valid_from DESC'
);

-- Automatic compression policy (compress data >30 days old)
SELECT add_compression_policy(
    'policies_history',
    INTERVAL '30 days'
);

-- Optional: Retention policy (auto-delete data >3 years old)
SELECT add_retention_policy(
    'policies_history',
    INTERVAL '3 years'
);
```

#### FR-3.3: Indexes
**Priority**: P0 (Critical)

- **FR-3.3.1**: Index on (is_current) for current state queries
- **FR-3.3.2**: Index on (effective_date, expiration_date) for date range queries
- **FR-3.3.3**: Index on (agent_id) for agent-specific queries
- **FR-3.3.4**: Index on (account_type) for segmentation
- **FR-3.3.5**: Index on (policy_id, valid_from) for history queries

#### FR-3.4: Data Integrity
**Priority**: P0 (Critical)

- **FR-3.4.1**: Enforce foreign key constraints (policies → accounts)
- **FR-3.4.2**: Validate exactly one is_current=true per policy_id
- **FR-3.4.3**: Ensure no overlapping valid_from/valid_to ranges
- **FR-3.4.4**: Maintain referential integrity on updates

#### FR-3.5: Continuous Aggregates (TimescaleDB)
**Priority**: P1 (High)

Implement auto-refreshing continuous aggregates for dashboard KPIs:

**FR-3.5.1**: Monthly Summary Aggregate
```sql
CREATE MATERIALIZED VIEW monthly_summary
WITH (timescaledb.continuous) AS
SELECT 
    time_bucket('1 month', effective_date) as month,
    account_type,
    COUNT(*) as policy_count,
    SUM(premium) as total_premium,
    SUM(commission_amount) as total_commission,
    AVG(CASE WHEN status = 'Renewed' THEN 1.0 ELSE 0.0 END) * 100 as renewal_rate
FROM policies_history
WHERE is_current = true
GROUP BY time_bucket('1 month', effective_date), account_type;

-- Auto-refresh every hour
SELECT add_continuous_aggregate_policy(
    'monthly_summary',
    start_offset => INTERVAL '1 month',
    end_offset => INTERVAL '1 hour',
    schedule_interval => INTERVAL '1 hour'
);
```

**FR-3.5.2**: Agent Performance Aggregate
```sql
CREATE MATERIALIZED VIEW agent_performance
WITH (timescaledb.continuous) AS
SELECT 
    time_bucket('1 week', effective_date) as week,
    agent_id,
    agent_name,
    COUNT(*) as policies_written,
    SUM(premium) as total_premium,
    SUM(commission_amount) as total_commission
FROM policies_history
WHERE is_current = true
GROUP BY time_bucket('1 week', effective_date), agent_id, agent_name;

-- Auto-refresh daily
SELECT add_continuous_aggregate_policy(
    'agent_performance',
    start_offset => INTERVAL '1 month',
    end_offset => INTERVAL '1 day',
    schedule_interval => INTERVAL '1 day'
);
```

**FR-3.5.3**: Benefits of Continuous Aggregates
- Incremental updates (only recalculate changed data)
- 10-100x faster than querying raw data
- Always fresh (auto-refresh on schedule)
- Non-blocking (no table locks during refresh)
- Used for dashboard KPIs and trend charts

### FR-4: Analytics & Reporting

#### FR-4.1: Core Reports
**Priority**: P0 (Critical)

**Daily Performance Report**
- New policies written (count, premium)
- Renewals processed
- Cancellations/lapses
- Net policy change
- Breakdown by account type

**Weekly Summary**
- Week-over-week metrics
- Top 10 agents by premium
- Renewal rate by type
- Commission earned

**Monthly Executive Dashboard**
- Month-over-month growth
- Year-over-year comparison
- KPI cards (policies, premium, renewal rate, commission)
- Trend charts (12-month)
- Account type distribution

#### FR-4.2: Commission Reports
**Priority**: P0 (Critical)

- **FR-4.2.1**: Commission by agent (top performers, rankings)
- **FR-4.2.2**: Commission by account type
- **FR-4.2.3**: Commission trend over time (monthly, quarterly)
- **FR-4.2.4**: Average commission per policy
- **FR-4.2.5**: Commission rate verification

#### FR-4.3: Retention Analysis
**Priority**: P1 (High)

- **FR-4.3.1**: Overall retention rate (renewed / eligible)
- **FR-4.3.2**: Retention rate by account type
- **FR-4.3.3**: Retention rate by agent
- **FR-4.3.4**: Cohort retention (by enrollment month)
- **FR-4.3.5**: Churn analysis (when policies lapse, by duration)
- **FR-4.3.6**: At-risk policy identification (expiring soon, low premium)

#### FR-4.4: Policy Lifecycle
**Priority**: P1 (High)

- **FR-4.4.1**: Lifecycle stage distribution (new, active, renewal, mature, at-risk)
- **FR-4.4.2**: Policy status changes (new, renewed, cancelled, lapsed)
- **FR-4.4.3**: Average policy lifetime by account type
- **FR-4.4.4**: Time to first renewal distribution
- **FR-4.4.5**: Individual policy history timeline

#### FR-4.5: Period Comparisons
**Priority**: P1 (High)

- **FR-4.5.1**: Month-over-month (MoM)
- **FR-4.5.2**: Quarter-over-quarter (QoQ)
- **FR-4.5.3**: Year-over-year (YoY)
- **FR-4.5.4**: Same period last year
- **FR-4.5.5**: Configurable custom date ranges

#### FR-4.6: Agent Performance
**Priority**: P1 (High)

- **FR-4.6.1**: Comprehensive scorecard (volume, premium, commission, retention)
- **FR-4.6.2**: Ranking/leaderboards
- **FR-4.6.3**: Productivity trends over time
- **FR-4.6.4**: Account type mix by agent
- **FR-4.6.5**: Agent comparison view

### FR-5: Visualization & BI Tool

#### FR-5.1: Metabase Setup
**Priority**: P0 (Critical)

- **FR-5.1.1**: Install and configure Metabase
- **FR-5.1.2**: Connect to database (PostgreSQL/ClickHouse)
- **FR-5.1.3**: Configure authentication (SSO optional for Phase 2)
- **FR-5.1.4**: Set up initial admin users

#### FR-5.2: Dashboard Creation
**Priority**: P0 (Critical)

Create the following dashboards:

1. **Executive Overview**
   - KPI cards (policies, premium, renewal, agents)
   - 12-month trend line chart
   - Account type pie chart
   - Top agents bar chart

2. **Agent Performance**
   - Personal scorecard (filtered by logged-in agent)
   - Individual KPIs and trends
   - Goal progress indicators

3. **Commission Summary**
   - Commission by agent (horizontal bar)
   - Commission trend (line chart)
   - Commission by type (donut chart)

4. **Retention Dashboard**
   - Retention rate trend (line chart)
   - Cohort retention table
   - Churn analysis bar chart
   - At-risk policies list

5. **Policy Lifecycle**
   - Lifecycle stage distribution (bar chart)
   - Status changes flow
   - Sample policy timeline

#### FR-5.3: Interactive Features
**Priority**: P1 (High)

- **FR-5.3.1**: Date range filters on all dashboards
- **FR-5.3.2**: Account type filter (Personal/Commercial/Trucking/All)
- **FR-5.3.3**: Agent filter (for stakeholder views)
- **FR-5.3.4**: Drill-down from charts to underlying data
- **FR-5.3.5**: Export capabilities (PDF, Excel, CSV)

#### FR-5.4: Scheduled Reports
**Priority**: P0 (Critical)

- **FR-5.4.1**: Daily agent performance email (8am)
- **FR-5.4.2**: Weekly executive summary email (Monday 9am)
- **FR-5.4.3**: Monthly comprehensive report (1st of month)
- **FR-5.4.4**: Configurable recipient groups
- **FR-5.4.5**: Report format options (PDF attachment, link, embedded charts)

#### FR-5.5: User Permissions
**Priority**: P0 (Critical)

- **FR-5.5.1**: Agent role: View only personal dashboards, filtered by agent_id
- **FR-5.5.2**: Stakeholder role: View all agency-wide dashboards
- **FR-5.5.3**: Admin role: Full access including user management
- **FR-5.5.4**: Row-level security for agent-specific data

### FR-6: Monitoring & Operations

#### FR-6.1: ETL Monitoring
**Priority**: P0 (Critical)

- **FR-6.1.1**: Log all sync operations (start time, end time, records processed)
- **FR-6.1.2**: Track API usage per sync
- **FR-6.1.3**: Monitor sync duration and alert if exceeds threshold
- **FR-6.1.4**: Dashboard showing ETL health metrics

#### FR-6.2: Data Quality Checks
**Priority**: P1 (High)

- **FR-6.2.1**: Validate record counts match Salesforce
- **FR-6.2.2**: Check for orphaned records (policies without accounts)
- **FR-6.2.3**: Detect anomalies (sudden drops, unexpected nulls)
- **FR-6.2.4**: Alert on data quality issues

#### FR-6.3: Alerting
**Priority**: P1 (High)

- **FR-6.3.1**: Email alerts on ETL failures
- **FR-6.3.2**: Slack/Teams notifications (optional)
- **FR-6.3.3**: Alert when API usage exceeds 90% of limit
- **FR-6.3.4**: Alert on database connection failures

#### FR-6.4: State Management
**Priority**: P0 (Critical)

- **FR-6.4.1**: Persist last sync timestamp per object
- **FR-6.4.2**: Track sync run history (success/failure, duration, records)
- **FR-6.4.3**: Support manual state reset for re-sync
- **FR-6.4.4**: Backup state before each sync

---

## Non-Functional Requirements

### NFR-1: Performance

#### NFR-1.1: Query Performance (With TimescaleDB Optimization)
- 95% of dashboard queries must complete in < 2 seconds (improved from 3s)
- 99% of dashboard queries must complete in < 5 seconds (improved from 10s)
- Individual report generation < 3 seconds (improved from 5s)
- Full dashboard load < 5 seconds (improved from 10s)

**Specific Query Types:**
- Simple indexed lookups: < 20ms
- Monthly summaries (time_bucket): < 200ms (5x improvement)
- 12-month trends: < 500ms (6-8x improvement)
- Period comparisons (YoY, MoM): < 400ms (8x improvement)
- Retention cohort analysis: < 800ms (10x improvement)
- Policy lifecycle queries: < 100ms (4x improvement)

#### NFR-1.2: ETL Performance (With TimescaleDB)
- Daily incremental sync completes in < 10 minutes (improved from 30 min)
- Initial full sync (500K records) completes in < 30 minutes (improved from 2 hours)
- Salesforce API calls stay under 10,000 per day (5% of limit)
- Insert rate: 100K+ rows/second (3-4x improvement)

#### NFR-1.3: Scalability
- Support up to 10M policy records without performance degradation (5x increase)
- Handle 500 concurrent dashboard users
- Process up to 100,000 policy changes per sync (2x increase)
- Database size: < 10GB for 2 years with compression (90% reduction from 100GB)

### NFR-2: Reliability

#### NFR-2.1: Availability
- ETL pipeline uptime: 99.5% (excluding maintenance windows)
- Dashboard availability: 99.9% during business hours (6am-8pm)
- Maximum unplanned downtime: 4 hours/month

#### NFR-2.2: Data Freshness
- Data lag < 24 hours from Salesforce
- Critical failures recovered within 4 hours
- Daily sync runs at consistent time (2am)

#### NFR-2.3: Error Recovery
- Automatic retry on transient failures (network, API limits)
- Graceful degradation (continue with partial sync if one object fails)
- Rollback capability on data corruption

### NFR-3: Security

#### NFR-3.1: Authentication
- Salesforce connection uses OAuth 2.0
- Database connections use encrypted credentials
- Metabase users authenticated via username/password (SSO in Phase 2)

#### NFR-3.2: Authorization
- Role-based access control in Metabase
- Row-level security for agent-specific data
- Admin actions require elevated privileges

#### NFR-3.3: Data Protection
- Salesforce credentials stored as environment variables (not in code)
- Database passwords encrypted at rest
- Audit log of all data access

#### NFR-3.4: Compliance
- Maintain audit trail for 2 years minimum
- Support data deletion requests (GDPR/CCPA)
- PII handling per company policy

### NFR-4: Maintainability

#### NFR-4.1: Code Quality
- Python code follows PEP 8 style guide
- SQL queries documented with inline comments
- Configuration externalized (environment variables)

#### NFR-4.2: Documentation
- README with setup instructions
- Inline code comments for complex logic
- Architecture diagrams
- Runbook for common operations

#### NFR-4.3: Monitoring
- Centralized logging (file-based, rotated daily)
- ETL metrics exposed (records processed, duration, errors)
- Dashboard usage tracking

#### NFR-4.4: Deployment
- One-command deployment from fresh VPS
- Database schema migrations versioned
- Rollback procedure documented

### NFR-5: Cost

#### NFR-5.1: Budget Constraints
- Total infrastructure cost: < $50/month
- Target: $25-30/month (Hetzner VPS)
- No per-user licensing costs
- No data volume charges
- No query/API usage fees

#### NFR-5.2: Resource Optimization
- Use Hetzner VPS (most cost-effective)
- Self-host all components (no managed services)
- Minimize Salesforce API calls through incremental sync
- Single VPS hosts database + ETL + Metabase
- Use open-source software exclusively

---

## Technical Architecture

### Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     Salesforce Cloud                         │
│         (Accounts, Policies, Contacts - Source)             │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ REST/Bulk API (HTTPS)
                        │ OAuth 2.0 Authentication
                        │ Daily Incremental Sync (2am)
                        │
                        ↓
┌─────────────────────────────────────────────────────────────┐
│              ETL Pipeline (Python 3.8+)                      │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   Extract    │→ │  Transform   │→ │     Load     │     │
│  │              │  │              │  │              │     │
│  │ • REST API   │  │ • Cleanse    │  │ • Upsert     │     │
│  │ • Bulk API   │  │ • Calculate  │  │ • Version    │     │
│  │ • LastMod    │  │ • Enrich     │  │ • Validate   │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
│                                                              │
│  Libraries: simple-salesforce, psycopg2, pandas             │
│  State: etl_state.json (tracks last sync timestamp)         │
│  Logs: /var/log/etl/ (daily rotation, 30-day retention)    │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ psycopg2 (PostgreSQL Protocol)
                        │ Connection Pool (max 10)
                        │ Insert rate: 100K+ rows/sec
                        │
                        ↓
┌─────────────────────────────────────────────────────────────┐
│    PostgreSQL 14+ with TimescaleDB 2.23+ Extension          │
│              (Time-Series Optimized Data Warehouse)         │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   accounts   │  │    agents    │  │  policies_   │     │
│  │              │  │              │  │   history    │     │
│  │ Standard     │  │ Standard     │  │ HYPERTABLE   │     │
│  │ Table        │  │ Table        │  │ (Partitioned)│     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
│                                                              │
│  TimescaleDB Features:                                      │
│  • Automatic time-based partitioning (monthly chunks)       │
│  • Compression: 90% storage savings (40GB → 4GB)           │
│  • Chunk pruning: 5-13x faster time-range queries          │
│  • Continuous aggregates: Auto-refreshing dashboards        │
│                                                              │
│  ┌──────────────────────────────────────────────┐          │
│  │ Continuous Aggregates (Auto-Refreshing)      │          │
│  │ • monthly_summary (hourly refresh)           │          │
│  │ • agent_performance (daily refresh)          │          │
│  │ • retention_metrics (daily refresh)          │          │
│  └──────────────────────────────────────────────┘          │
│                                                              │
│  Indexes: is_current, dates, agent_id, account_type        │
│  Size: ~4GB for 2 years (compressed), ~10GB uncompressed   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ JDBC/PostgreSQL Connection
                        │ Read-only user for Metabase
                        │
                        ↓
┌─────────────────────────────────────────────────────────────┐
│              Metabase v0.48+ (BI & Reporting)               │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │ Dashboards   │  │    Reports   │  │  Schedules   │     │
│  │              │  │              │  │              │     │
│  │ • Executive  │  │ • SQL Queries│  │ • Daily 8am  │     │
│  │ • Agent      │  │ • Saved Views│  │ • Weekly Mon │     │
│  │ • Commission │  │ • Filters    │  │ • Monthly 1st│     │
│  │ • Retention  │  │ • Exports    │  │ • Email/PDF  │     │
│  │ • Lifecycle  │  │ • Drill-down │  │ • Slack      │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
│                                                              │
│  Queries continuous aggregates for instant KPIs             │
│  Uses time_bucket() for optimized time-series queries       │
│  Deployment: Docker container (same VPS)                    │
│  Authentication: Username/Password (SSO optional Phase 2)   │
│  Permissions: Agent, Stakeholder, Admin roles              │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ HTTPS / Email / Slack Webhook
                        │ Port 3000 (reverse proxy via Nginx)
                        │
                        ↓
┌─────────────────────────────────────────────────────────────┐
│                       End Users                              │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │ 200 Agents   │  │ 20 Stakeholde│  │  3 Admins    │     │
│  │              │  │              │  │              │     │
│  │ • Personal   │  │ • All Agency │  │ • User Mgmt  │     │
│  │   Dashboards │  │   Dashboards │  │ • ETL Mgmt   │     │
│  │ • Commission │  │ • Executive  │  │ • DB Admin   │     │
│  │   Reports    │  │   Reports    │  │ • Monitoring │     │
│  │ • Sub-second │  │ • Real-time  │  │ • TimescaleDB│     │
│  │   Load Times │  │   KPIs       │  │   Tuning     │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
└─────────────────────────────────────────────────────────────┘

All components run on single Hetzner VPS CPX31 (€13.90/month)
TimescaleDB adds 5-13x query performance, 90% storage savings
```

### Component Specifications

#### ETL Pipeline
- **Language**: Python 3.8+
- **Libraries**: 
  - simple-salesforce 1.12.6 (Salesforce API client)
  - psycopg2-binary 2.9.9 (PostgreSQL connector)
  - pandas 2.1.4 (data transformation)
- **Database Extension**: TimescaleDB 2.23+ (time-series optimization)
- **Scheduling**: Cron (daily at 2am)
- **State Management**: JSON file (etl_state.json)
- **Logging**: Daily file rotation, 30-day retention

#### Database
- **PostgreSQL 14+ with TimescaleDB Extension**
  - PostgreSQL 14+ as base (mature, stable, well-documented)
  - **TimescaleDB 2.23+** extension for time-series optimization
  - 5-13x faster time-based queries (hypertables, chunk pruning)
  - 90% storage savings via automatic compression
  - Continuous aggregates for real-time dashboard updates
  - 100% PostgreSQL compatible (zero application changes)
  - Scales to 100M+ records with consistent performance

#### BI Tool
- **Product**: Metabase (open-source)
- **Version**: Latest stable (v0.48+)
- **Deployment**: Docker container on same VPS
- **Metadata Storage**: PostgreSQL (same instance as data warehouse)
- **Authentication**: Username/password (SSO optional in Phase 2)
- **Cost**: $0 (self-hosted open-source)

#### Infrastructure
- **VPS Provider**: Hetzner (recommended) or DigitalOcean
  - **Recommended Plan**: Hetzner CPX31
- **Specs**: 
  - 8GB RAM
  - 4 vCPU cores
  - 160GB NVMe SSD storage
  - 20TB bandwidth
- **OS**: Ubuntu 22.04 LTS
- **Monthly Cost**: €13.90 (~$15) for Hetzner, $48 for DigitalOcean
- **Location**: Choose region closest to your office for best latency

### Data Flow

1. **Nightly Sync (2am)**
   ```
   Cron triggers → ETL Pipeline starts
   → Load last sync state
   → Query Salesforce for changes
   → Transform data
   → Load to database with versioning
   → Update state file
   → Log results
   ```

2. **Dashboard Access (Real-time)**
   ```
   User logs in → Metabase
   → Queries database
   → Renders visualizations
   → User interacts (filters, drills down)
   ```

3. **Scheduled Reports**
   ```
   Metabase scheduler triggers
   → Executes query
   → Generates PDF/email
   → Sends to recipients
   ```

### Database Schema Design

#### Versioning Strategy (SCD Type 2)

**Example: Policy premium changes over time**

```sql
policy_id | premium | status  | valid_from | valid_to   | is_current
----------|---------|---------|------------|------------|------------
POL001    | 1200.00 | Active  | 2024-01-15 | 2024-06-15 | false
POL001    | 1350.00 | Active  | 2024-06-15 | 9999-12-31 | true
```

**Querying current state**:
```sql
SELECT * FROM policies_history WHERE is_current = true;
```

**Querying historical state (as of June 1)**:
```sql
SELECT * FROM policies_history 
WHERE '2024-06-01' BETWEEN valid_from AND valid_to;
```

---

## Implementation Plan

### Phase 1: Foundation (Weeks 1-2)

**Week 1: Infrastructure Setup**
- ✅ Provision Hetzner VPS CPX31 (€13.90/month)
  - 8GB RAM, 4 vCPU, 160GB NVMe SSD
  - Choose datacenter location (US, EU, or Asia)
- ✅ Install PostgreSQL 14+ on Ubuntu 22.04 LTS
- ✅ Install Python 3.8+, pip, Docker
- ✅ Configure firewall (UFW): Allow SSH, PostgreSQL (5432), Metabase (3000)
- ✅ Set up SSH key authentication (disable password auth)
- ✅ Install monitoring tools (htop, pg_stat_statements)
- ✅ Configure automatic security updates

**Week 2: Database Setup & TimescaleDB**
- ✅ Run setup_database.py (create schema)
- ✅ **Install TimescaleDB extension**
  - `apt install postgresql-14-timescaledb-2`
  - Enable in postgresql.conf
  - Create extension in database
- ✅ **Convert policies_history to hypertable**
  - Automatic time-based partitioning (monthly chunks)
  - Enable compression policies (90% storage savings)
  - Verify chunk creation and compression
- ✅ **Create continuous aggregates**
  - Monthly/weekly summaries
  - Dashboard KPIs (auto-refreshing)
- ✅ Configure Salesforce credentials (.env file)
- ✅ Test ETL with sample data
- ✅ Perform initial full sync
- ✅ Validate data integrity and query performance

**Deliverables**:
- Running database with sample data
- ETL pipeline successfully syncing Salesforce data
- Logs showing successful sync operations

### Phase 2: Analytics & Visualization (Weeks 3-4)

**Week 3: Metabase Setup**
- ✅ Install Metabase via Docker
- ✅ Connect to PostgreSQL database
- ✅ Create user accounts (agents, stakeholders, admins)
- ✅ Set up collections and permissions

**Week 4: Dashboard Creation**
- ✅ Import SQL queries from library
- ✅ Create 5 core dashboards:
  - Executive Overview
  - Agent Performance
  - Commission Summary
  - Retention Dashboard
  - Policy Lifecycle
- ✅ Configure filters and interactivity
- ✅ Set up scheduled email reports

**Deliverables**:
- 5 functional dashboards
- User access configured
- Scheduled reports running

### Phase 3: Deployment & Training (Weeks 5-6)

**Week 5: Production Hardening**
- ✅ Configure daily cron job for ETL
- ✅ Set up database backups (daily)
- ✅ Configure log rotation
- ✅ Set up monitoring alerts
- ✅ Document runbook

**Week 6: User Training & Rollout**
- ✅ Train 3-5 power users (stakeholders)
- ✅ Create user documentation
- ✅ Record training videos
- ✅ Soft launch to 20 stakeholders
- ✅ Gather feedback

**Deliverables**:
- Production system running 24/7
- Trained users
- Documentation complete

### Phase 4: Optimization & Scale (Weeks 7-8)

**Week 7: Optimization**
- ✅ Analyze slow queries, add indexes
- ✅ Optimize dashboard performance
- ✅ Tune ETL pipeline
- ✅ Add monitoring dashboards

**Week 8: Full Rollout**
- ✅ Roll out to all 200 agents
- ✅ Provide training sessions
- ✅ Set up support channel
- ✅ Monitor adoption metrics

**Deliverables**:
- System rolled out to all users
- Performance optimized
- Support processes in place

### Phase 5: Enhancements (Ongoing)

**Future Enhancements** (prioritize based on feedback):
- Add Claims data integration
- Predictive analytics (churn risk models)
- Real-time dashboards (< 5 min lag)
- Mobile-optimized views
- SSO integration
- Advanced agent scorecards
- Goal tracking and alerts
- Integration with other systems

---

## Testing Requirements

### Test Categories

#### 1. ETL Testing

**Unit Tests**:
- Data extraction from Salesforce
- Data transformation logic
- SCD Type 2 versioning logic
- Error handling and retries

**Integration Tests**:
- End-to-end sync (Salesforce → Database)
- API limit handling
- State management (resume from failure)

**Data Quality Tests**:
- Record count validation
- Data type validation
- Referential integrity checks
- Null value handling

**Test Cases**:
```
TC-ETL-001: Initial full sync completes successfully
TC-ETL-002: Incremental sync fetches only changed records
TC-ETL-003: Policy version created on premium change
TC-ETL-004: Policy version NOT created when no changes
TC-ETL-005: ETL handles API limit gracefully
TC-ETL-006: ETL resumes from failure point
TC-ETL-007: Orphaned records handled correctly
```

#### 2. Analytics Testing

**Query Performance Tests**:
- Measure query execution time for all reports
- Verify indexes used correctly
- Test with large datasets (1M+ records)

**Data Accuracy Tests**:
- Commission calculations match Salesforce
- Retention rates computed correctly
- Period comparisons accurate
- Aggregations verified against source

**Test Cases**:
```
TC-ANA-001: Commission by agent matches Salesforce
TC-ANA-002: Retention rate calculation verified
TC-ANA-003: YoY comparison shows correct deltas
TC-ANA-004: Policy history query returns all versions
TC-ANA-005: Dashboard filters work correctly
```

#### 3. User Acceptance Testing (UAT)

**Agent Scenarios**:
- Login and view personal dashboard
- Filter by date range
- View commission report
- Export data to Excel

**Stakeholder Scenarios**:
- View executive dashboard
- Compare MoM/YoY performance
- Identify top/bottom performers
- Run ad-hoc queries

**Test Cases**:
```
TC-UAT-001: Agent sees only their own data
TC-UAT-002: Stakeholder sees all agency data
TC-UAT-003: Scheduled report delivered via email
TC-UAT-004: Dashboard loads in < 10 seconds
TC-UAT-005: Export to PDF works correctly
```

#### 4. Performance Testing

**Load Tests**:
- 100 concurrent users accessing dashboards
- Large query processing (1M+ records)
- ETL sync with 50K policy changes

**Stress Tests**:
- Maximum concurrent users (500)
- Database at 80% capacity
- API rate limit scenarios

**Test Cases**:
```
TC-PERF-001: Dashboard responds in < 3s with 100 users
TC-PERF-002: ETL completes in < 30 min for daily sync
TC-PERF-003: Query returns in < 10s for 1M records
```

#### 5. Security Testing

**Authentication Tests**:
- Login with valid/invalid credentials
- Session timeout after inactivity
- Password reset flow

**Authorization Tests**:
- Agent cannot access other agent's data
- Stakeholder can access all data
- Admin can manage users

**Test Cases**:
```
TC-SEC-001: Agent A cannot see Agent B's dashboard
TC-SEC-002: Unauthorized API access denied
TC-SEC-003: Salesforce credentials encrypted
```

---

## Success Criteria

### Launch Criteria (Must Have)

- ✅ ETL pipeline runs successfully for 7 consecutive days
- ✅ All 5 core dashboards functional
- ✅ Data accuracy validated (spot checks match Salesforce)
- ✅ User permissions configured correctly
- ✅ Scheduled reports sending on time
- ✅ Database backups working
- ✅ Monitoring and alerting operational
- ✅ Documentation complete

### Success Metrics (3 Months Post-Launch)

**Adoption**:
- 80% of agents logging in weekly
- 100% of stakeholders using dashboards
- 50+ custom reports created by users

**Performance**:
- 95% of queries < 3 seconds
- 99.9% dashboard uptime
- ETL failure rate < 1%

**Business Impact**:
- Time to generate reports reduced by 80%
- Data lag reduced from 3 days to < 24 hours
- Cost savings: $197,280/year vs Salesforce CRM Analytics

**User Satisfaction**:
- NPS score > 50
- 85% users rate platform as "good" or "excellent"
- < 10 support tickets per week

---

## Risks & Mitigation

### Technical Risks

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Salesforce API limit exceeded | High | Medium | Monitor usage, use bulk API, implement buffer |
| Database performance degrades | High | Low | Regular index optimization, query tuning |
| ETL pipeline fails | High | Medium | Automatic retry, alerting, manual fallback |
| Data corruption | Critical | Low | Validation checks, backups, rollback procedure |
| VPS downtime | Medium | Low | Multi-region deployment (Phase 2), SLA monitoring |

### Business Risks

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Low user adoption | High | Medium | Training, change management, user-friendly design |
| Salesforce schema changes | Medium | Medium | Flexible ETL design, version control |
| Compliance issues | High | Low | Audit trail, data retention policy, access controls |
| Budget overruns | Low | Low | Fixed-price VPS, no usage-based costs |

### Operational Risks

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Key person dependency | Medium | Medium | Documentation, knowledge transfer, backup admin |
| Maintenance burden | Medium | Medium | Automation, monitoring, runbooks |
| Security breach | Critical | Low | Encryption, access controls, regular audits |

---

## Dependencies

### External Dependencies

| Dependency | Provider | Risk Level | Mitigation Strategy |
|------------|----------|------------|---------------------|
| Salesforce API | Salesforce | Low | Source system - no alternative, but implement robust error handling |
| VPS Infrastructure | Hetzner | Low | Consider multi-region deployment in Phase 2 if uptime critical |
| PostgreSQL | Open Source | Very Low | Active community, stable releases, long-term support |
| TimescaleDB | Open Source (Timescale Inc.) | Very Low | Apache 2.0 license, 12K+ production deployments, mature (8+ years) |
| Metabase | Open Source | Low | Alternative BI tools available (Superset, Redash) if needed |
| Python Libraries | Open Source | Low | Pinned versions in requirements.txt, minimal dependencies |

### Internal Dependencies

| Dependency | Owner | Status | Notes |
|------------|-------|--------|-------|
| Salesforce access | IT Admin | Pending | Need API user created |
| VPS budget approval | Finance | Pending | $50/month |
| User training time | Management | Pending | 2 hours per user |
| Field name documentation | Salesforce Admin | Pending | Custom field mappings |

---

## Open Questions

1. **Q**: What is the exact Salesforce custom object name for policies?
   **A**: TBD - Need to confirm with Salesforce admin

2. **Q**: Are there any compliance requirements for data retention?
   **A**: TBD - Check with legal/compliance team

3. **Q**: Should we include Claims data in Phase 1 or Phase 2?
   **A**: TBD - Discuss with stakeholders

4. **Q**: What is the preferred VPS provider?
   **A**: **Hetzner CPX31** (recommended) - €13.90/month for excellent value
   - Alternative: DigitalOcean 8GB droplet ($48/month) if US-based needed
   - Alternative: Vultr 8GB instance ($24/month)
   - Hetzner offers best price/performance ratio

5. **Q**: Do we need SSO integration with existing identity provider?
   **A**: Not required for Phase 1, can add in Phase 2

6. **Q**: What is the data retention policy for historical versions?
   **A**: TBD - Currently planning for unlimited retention

---

## Appendices

### Appendix A: Glossary

| Term | Definition |
|------|------------|
| **SCD Type 2** | Slowly Changing Dimension Type 2 - tracks historical changes by creating new records |
| **ETL** | Extract, Transform, Load - data pipeline process |
| **Incremental Sync** | Only fetching changed records since last sync |
| **API Limit** | Salesforce daily limit on API calls (220K for Enterprise) |
| **Metabase** | Open-source business intelligence tool |
| **PostgreSQL** | Open-source relational database management system (RDBMS) |
| **TimescaleDB** | PostgreSQL extension for time-series data optimization (hypertables, compression, continuous aggregates) |
| **Hypertable** | TimescaleDB's abstraction that automatically partitions time-series data into chunks |
| **Continuous Aggregate** | TimescaleDB's auto-refreshing materialized view that incrementally updates |
| **time_bucket()** | TimescaleDB function for grouping time-series data by arbitrary intervals |
| **Chunk Pruning** | TimescaleDB optimization that only scans relevant time partitions |
| **VPS** | Virtual Private Server - virtualized server instance |
| **Bulk API** | Salesforce API optimized for large data operations |
| **SOQL** | Salesforce Object Query Language - SQL-like query language for Salesforce |
| **SCD** | Slowly Changing Dimension - data warehousing concept for tracking changes |

### Appendix B: References

- [Salesforce API Documentation](https://developer.salesforce.com/docs/apis)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [TimescaleDB Documentation](https://docs.timescale.com/)
- [TimescaleDB GitHub Repository](https://github.com/timescale/timescaledb)
- [Metabase Documentation](https://www.metabase.com/docs/latest/)
- [Simple Salesforce Library](https://github.com/simple-salesforce/simple-salesforce)
- [TimescaleDB Best Practices](https://docs.timescale.com/use-timescale/latest/)

### Appendix C: File Structure

```
salesforce-etl/
├── etl_pipeline.py          # Main ETL script
├── setup_database.py        # Database initialization
├── requirements.txt         # Python dependencies
├── config/
│   ├── env.template         # Configuration template
│   └── etl_state.json       # Sync state (generated)
├── logs/
│   └── etl_YYYYMMDD.log    # Daily logs
└── README.md               # Setup instructions
```

### Appendix D: SQL Query Library

See separate document: `sql-queries.md`

Contains 20+ production-ready queries for:
- Overview reports
- Commission analysis
- Retention metrics
- Policy lifecycle
- Agent performance

---

## Approval

| Role | Name | Signature | Date |
|------|------|-----------|------|
| Product Owner | | | |
| Technical Lead | | | |
| Stakeholder Rep | | | |
| IT Manager | | | |

---

**Document Version History**

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2025-12-10 | Analytics Team | Initial draft |

---

**End of PRD**
