# Emergency Runbooks

# Emergency Response Procedures

This document contains step-by-step procedures for handling critical system failures. All team members should familiarize themselves with these procedures and know where to find them during an incident.

**Emergency Contact Information:**

- **On-Call Engineer:** Eldon Rey Bayacag ([eldon@loanark.com](mailto:eldon@loanark.com))
- **Escalation:** Don Stolan
- **Slack Channel:** #ai-testing (for fallback notifications)
- **Critical Alerts:** Check #incidents channel

---

## 🔴 Critical Incident Response Protocol

**Severity Levels:**

- **P0 (Critical):** Complete system outage, data loss risk, security breach
- **P1 (High):** Major feature broken, affecting multiple users
- **P2 (Medium):** Minor feature broken, workaround available
- **P3 (Low):** Cosmetic issues, no impact on functionality

**Response Time SLAs:**

- P0: Immediate response, 15-minute acknowledgment
- P1: 1-hour response, 4-hour resolution target
- P2: Same-day response, 1-day resolution target
- P3: Next business day response

**Incident Communication:**

1. Acknowledge the incident in #incidents channel
2. Provide status updates every 30 minutes for P0, hourly for P1
3. Document all actions taken in incident log
4. Post-mortem required for all P0 and P1 incidents within 48 hours

---

## Runbook 1: Arive API Outage

### Symptoms

- Webhook deliveries failing with timeout errors
- Authentication failures when connecting to Arive API
- 500/502/503 errors from Arive endpoints
- No new loan data appearing in system for extended period
- Inngest functions failing with "Arive API unreachable" errors

### Detection

- Inngest dashboard shows repeated failures for `sync-loan-from-arive` function
- Error spike in Vercel logs with Arive API errors
- Missing webhook deliveries (check Arive webhook logs)
- Users report stale loan data ("last synced" timestamp is old)

### Immediate Actions (5 minutes)

**Step 1: Verify the outage**

```bash
# Test Arive API directly
curl -X POST [https://api.arive.com/api/auth/login](https://api.arive.com/api/auth/login) \
  -H "X-API-KEY: $ARIVE_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "clientId": "$ARIVE_CLIENT_ID",
    "secret": "$ARIVE_SECRET_KEY",
    "apiKey": "$ARIVE_API_KEY"
  }'
```

**Step 2: Check Arive status**

- Check Arive's status page (if available)
- Contact Arive support: [support@arive.com](mailto:support@arive.com)
- Check if other Arive customers are affected (mortgage industry forums/Slack groups)

**Step 3: Notify team**

- Post in #incidents: "⚠️ Arive API appears to be down. Investigating. No action needed from team."
- Update status page if you have one

### Recovery Steps

**If Arive API is confirmed down (not our issue):**

1. **Pause Inngest sync functions temporarily** (prevents error spam)
    - Go to Inngest dashboard
    - Pause `sync-all-loans-daily` cron function
    - Let individual webhook-triggered syncs fail naturally (they'll retry automatically)
2. **Monitor Arive status** every 30 minutes
3. **When Arive recovers:**
    - Resume Inngest sync functions
    - Manually trigger full reconciliation: `POST /api/jobs/reconcile-all-loans`
    - Monitor Inngest dashboard for 1 hour to ensure successful sync
    - Verify random sample of loans updated correctly in Supabase

**If issue is on our side:**

1. **Check authentication token expiry**

```tsx
// In Inngest dashboard, manually run test function
inngest.send({
  name: 'arive/test.auth',
  data: {}
});
```

1. **Check API key validity**
- Log into Arive UI
- Navigate to Settings → API Integrations
- Verify API keys match environment variables
- Regenerate keys if needed and update Vercel environment variables
1. **Check rate limiting**
- Review API call frequency in logs
- If hitting rate limits, add exponential backoff
- Contact Arive to increase rate limits

### Post-Recovery Actions

1. **Verify data integrity**

```sql
-- Check for loans not synced during outage
SELECT arive_loan_id, updated_at 
FROM loans 
WHERE updated_at < NOW() - INTERVAL '4 hours'
ORDER BY updated_at ASC
LIMIT 50;
```

1. **Run full reconciliation job** to catch any missed updates
2. **Document incident**
    - Duration of outage
    - Root cause
    - Number of loans affected
    - Recovery actions taken
    - Prevention measures

### Prevention

- Implement circuit breaker pattern for Arive API calls
- Set up monitoring alerts for API error rate > 10%
- Implement local caching for read-heavy operations
- Create offline mode indicator in UI
- Document Arive support contact and SLA

### Escalation

- **If outage > 2 hours:** Contact Arive account manager
- **If outage > 4 hours:** Notify Jared and Don
- **If outage > 8 hours:** Consider manual data entry workflow

---

## Runbook 2: Supabase Connection Loss

### Symptoms

- "Unable to connect to database" errors in logs
- Blank pages in UI with loading spinners that never complete
- API routes returning 500 errors
- Inngest functions failing with Supabase connection errors
- "connect ETIMEDOUT" or "connect ECONNREFUSED" errors

### Detection

- Vercel logs show Supabase connection errors
- Inngest dashboard shows all functions failing
- Users report "Something went wrong" error messages
- Supabase dashboard is inaccessible
- Health check endpoint `/api/health` returns 500

### Immediate Actions (5 minutes)

**Step 1: Verify Supabase status**

```bash
# Test connection directly
psql "postgresql://postgres:[password]@[project-ref].[supabase.co:5432/postgres](http://supabase.co:5432/postgres)"

# Or use Supabase client
curl https://[project-ref].[supabase.co/rest/v1/loans?limit=1](http://supabase.co/rest/v1/loans?limit=1) \
  -H "apikey: $SUPABASE_ANON_KEY"
```

**Step 2: Check Supabase dashboard**

- Login to Supabase dashboard ([supabase.com](http://supabase.com))
- Check project status page
- Review infrastructure health
- Check for ongoing maintenance

**Step 3: Notify team**

- Post in #incidents: "🔴 P0: Supabase database connection lost. System is DOWN. Investigating."
- Update any status page

### Recovery Steps

**If Supabase infrastructure issue:**

1. **Check Supabase status page:** [status.supabase.com](http://status.supabase.com)
2. **Contact Supabase support:**
    - [support@supabase.io](mailto:support@supabase.io)
    - Open ticket in dashboard
    - Post in Supabase Discord (fastest response)
3. **Monitor recovery:**
    - Wait for Supabase team to resolve
    - Test connection every 15 minutes

**If configuration issue (most common):**

1. **Check connection pool exhaustion**

```sql
-- Run in Supabase SQL editor
SELECT count(*) as connection_count 
FROM pg_stat_activity 
WHERE datname = 'postgres';

-- If near limit (default 60), kill idle connections
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE state = 'idle'
AND state_change < NOW() - INTERVAL '5 minutes';
```

1. **Check environment variables**
- Verify Vercel environment variables match Supabase project
- Check for expired or rotated database passwords
- Verify project reference ID is correct
1. **Check database size/limits**
- Login to Supabase dashboard
- Check Database → Usage
- If near plan limits, upgrade plan or clean up data
1. **Check Row Level Security policies**

```sql
-- Temporarily disable RLS for testing (re-enable immediately after)
ALTER TABLE loans DISABLE ROW LEVEL SECURITY;
-- Try connection
-- Re-enable
ALTER TABLE loans ENABLE ROW LEVEL SECURITY;
```

**If network/DNS issue:**

1. **Test DNS resolution**

```bash
nslookup [project-ref].[supabase.co](http://supabase.co)
dig [project-ref].[supabase.co](http://supabase.co)
```

1. **Check Vercel region**
- Ensure Vercel functions are in same region as Supabase (ideally)
- Check Vercel status page
1. **Try direct IP connection** (temporary diagnostic)

### Post-Recovery Actions

1. **Verify data integrity**

```sql
-- Check for any corrupted data
SELECT * FROM loans WHERE updated_at IS NULL;
SELECT * FROM borrowers WHERE loan_id NOT IN (SELECT arive_loan_id FROM loans);
```

1. **Check for missed webhook events**
- Review Inngest event log for failed events during outage
- Manually replay critical events if needed
1. **Run health checks**

```bash
curl [https://your-domain.vercel.app/api/health](https://your-domain.vercel.app/api/health)
```

1. **Document incident**
    - Outage duration
    - Root cause analysis
    - Data affected
    - User impact
    - Prevention plan

### Prevention

- Implement connection pooling (PgBouncer)
- Set connection timeouts and retry logic
- Monitor connection pool usage
- Set up alerts for connection failures > 5 in 5 minutes
- Implement database health check endpoint
- Consider read replicas for high-traffic queries
- Document connection limits for current plan

### Escalation

- **If outage > 30 minutes:** Page Supabase support
- **If outage > 1 hour:** Notify Don and Jared, prepare for extended downtime
- **If outage > 2 hours:** Consider temporary static site with status message

---

## Runbook 3: Scheduled Cron Job Failures

### Symptoms

- Daily reconciliation job not running at scheduled time (2 AM)
- Inngest dashboard shows failed cron job executions
- "Last synced" timestamp in UI shows data older than 24 hours
- Loan data not updating after manual changes in Arive
- Users report stale loan information

### Detection

- Inngest dashboard shows `sync-all-loans-daily` function failed
- No successful sync logs in past 24 hours
- Monitoring alert: "No successful reconciliation in 24 hours"
- Manual check: Create test loan in Arive, run manual sync, verify it appears
- Check sync_logs table for recent failures

### Immediate Actions (5 minutes)

**Step 1: Check Inngest cron job status**

- Login to Inngest dashboard
- Navigate to Functions → `sync-all-loans-daily`
- Check recent executions and error logs
- Verify cron schedule is still active

**Step 2: Check for blocking errors**

```sql
-- Check recent sync failures
SELECT * FROM sync_logs
WHERE status = 'failed'
AND created_at > NOW() - INTERVAL '24 hours'
ORDER BY created_at DESC
LIMIT 20;
```

**Step 3: Notify team**

- Post in #incidents: "⚠️ Daily loan sync job failing. Data may be stale. Investigating."

### Recovery Steps

**Scenario 1: Arive API unavailable during cron run**

1. **Wait for API recovery**
- Check if Arive API is currently accessible (see Runbook 1)
- If API is now available, manually trigger sync
1. **Manual trigger**

```bash
# Trigger reconciliation via API
curl -X POST [https://your-domain.vercel.app/api/jobs/reconcile-all-loans](https://your-domain.vercel.app/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_API_KEY"
```

1. **Monitor execution**
- Watch Inngest dashboard for completion
- Verify loans table updated_at timestamps are recent

**Scenario 2: Inngest function configuration issue**

1. **Check Inngest environment variables in Vercel**
- `INNGEST_EVENT_KEY`
- `INNGEST_SIGNING_KEY`
- Verify they match Inngest dashboard
1. **Check cron schedule**

```tsx
// Verify in code: inngest/functions/sync-all-loans.ts
{ cron: '0 2 * * *' } // Should be daily at 2 AM
```

1. **Check Inngest function status**
- Verify function is not paused in Inngest dashboard
- Check for any disabled functions

**Scenario 3: Database connection issues during sync**

1. **Check Supabase connection**
- See Runbook 2 for Supabase troubleshooting
- Verify connection pool not exhausted
1. **Check for long-running queries**

```sql
-- Kill any hung sync operations
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE query ILIKE '%loans%'
AND state = 'active'
AND query_start < NOW() - INTERVAL '1 hour';
```

**Scenario 4: Rate limiting from Arive**

1. **Check API error logs**

```bash
# In Vercel logs, search for:
429 Too Many Requests
```

1. **Reduce concurrency temporarily**

```tsx
// In reconciliation function
{ concurrency: 3 } // Reduce from 5 to 3
```

1. **Add delay between API calls**

```tsx
await new Promise(resolve => setTimeout(resolve, 1000)); // 1 second delay
```

### Post-Recovery Actions

1. **Verify data freshness**

```sql
-- Check that loans were recently updated
SELECT COUNT(*) as recently_synced
FROM loans
WHERE updated_at > NOW() - INTERVAL '2 hours';

-- Should be > 0 after successful sync
```

1. **Check for missed loans**

```sql
-- Find loans not synced in 48 hours
SELECT arive_loan_id, originator_email, updated_at
FROM loans
WHERE updated_at < NOW() - INTERVAL '48 hours'
AND archived = false
ORDER BY updated_at ASC;
```

1. **Document incident**
    - How many sync attempts failed?
    - Root cause?
    - How long was data stale?
    - User impact?

### Prevention

- Set up monitoring alert: "No successful sync in 24 hours"
- Add backup cron job at different time (e.g., 8 AM)
- Implement retry logic with exponential backoff
- Add circuit breaker for Arive API calls
- Log detailed error context for faster debugging
- Set up Slack alerts on 3 consecutive failures
- Add health check endpoint that shows last successful sync

### Escalation

- **If cron job failing > 24 hours:** Notify Don and Jared
- **If cron job failing > 48 hours:** Enable manual sync UI for loan officers
- **If root cause unclear:** Schedule emergency team meeting

---

## Runbook 4: Data Sync Inconsistency

### Symptoms

- Loan data in our system doesn't match Arive
- User reports incorrect loan status or amounts
- Duplicate loan records
- Missing borrower information
- Orphaned borrower records (no matching loan)

### Detection

- User reports data discrepancy
- Automated reconciliation job flags mismatches
- Data validation checks fail
- Audit logs show unexpected data changes

### Immediate Actions (10 minutes)

**Step 1: Identify scope**

```sql
-- Find loans with stale data (not updated in 24 hours)
SELECT arive_loan_id, originator_email, updated_at
FROM loans
WHERE updated_at < NOW() - INTERVAL '24 hours'
ORDER BY updated_at ASC;

-- Find duplicate loans
SELECT arive_loan_id, COUNT(*)
FROM loans
GROUP BY arive_loan_id
HAVING COUNT(*) > 1;

-- Find orphaned borrowers
SELECT [b.id](http://b.id), [b.loan](http://b.loan)_id, b.first_name, b.last_name
FROM borrowers b
LEFT JOIN loans l ON [b.loan](http://b.loan)_id = l.arive_loan_id
WHERE l.arive_loan_id IS NULL;
```

**Step 2: Verify specific loan in Arive**

- Login to Arive UI
- Search for reported loan
- Compare all fields with our database
- Document differences

**Step 3: Check sync logs**

```sql
SELECT * FROM sync_logs
WHERE loan_id = 'REPORTED_LOAN_ID'
ORDER BY created_at DESC
LIMIT 20;
```

### Recovery Steps

**For single loan inconsistency:**

1. **Manually trigger sync for affected loan**

```tsx
// Via Inngest
await inngest.send({
  name: 'arive/loan.sync',
  data: { loanId: 'AFFECTED_LOAN_ID' }
});
```

1. **Verify sync completed successfully**
- Check Inngest dashboard for function execution
- Query database to confirm data updated

**For multiple loans affected:**

1. **Run full reconciliation**

```bash
# Trigger via API
curl -X POST [https://your-domain.vercel.app/api/jobs/reconcile-all-loans](https://your-domain.vercel.app/api/jobs/reconcile-all-loans) \
  -H "Authorization: Bearer $ADMIN_API_KEY"
```

1. **Monitor reconciliation progress**
- Watch Inngest dashboard
- Check sync_logs table

**For duplicate records:**

1. **Identify canonical record** (most recently updated)

```sql
SELECT * FROM loans
WHERE arive_loan_id = 'DUPLICATE_ID'
ORDER BY updated_at DESC;
```

1. **Delete duplicates** (keep newest)

```sql
-- Move borrowers to canonical loan first
UPDATE borrowers
SET loan_id = (SELECT arive_loan_id FROM loans WHERE arive_loan_id = 'ID' ORDER BY updated_at DESC LIMIT 1)
WHERE loan_id = 'ID';

-- Delete duplicate loan records
DELETE FROM loans
WHERE arive_loan_id = 'ID'
AND id NOT IN (
  SELECT id FROM loans WHERE arive_loan_id = 'ID' ORDER BY updated_at DESC LIMIT 1
);
```

**For orphaned borrowers:**

1. **Check if loan exists in Arive**
- Query Arive API for loan
- If exists, sync loan
- If doesn't exist, soft-delete borrower records
1. **Clean up orphans**

```sql
-- Soft delete (preferred)
UPDATE borrowers
SET deleted_at = NOW()
WHERE id IN (
  SELECT [b.id](http://b.id) FROM borrowers b
  LEFT JOIN loans l ON [b.loan](http://b.loan)_id = l.arive_loan_id
  WHERE l.arive_loan_id IS NULL
);
```

### Post-Recovery Actions

1. **Run data validation checks**

```sql
-- Verify referential integrity
SELECT 'OK' as status
WHERE NOT EXISTS (
  SELECT 1 FROM borrowers b
  LEFT JOIN loans l ON [b.loan](http://b.loan)_id = l.arive_loan_id
  WHERE l.arive_loan_id IS NULL AND b.deleted_at IS NULL
);
```

1. **Notify affected users**
- If data was incorrect for extended period, notify loan officers
- Apologize for inconvenience
- Explain what was fixed
1. **Root cause analysis**
- Review transformation logic
- Check for race conditions
- Review Inngest retry behavior
- Check webhook delivery logs

### Prevention

- Implement daily reconciliation job comparing Supabase vs Arive
- Add data validation checks before inserting to database
- Implement upsert logic with proper unique constraints
- Add foreign key constraints
- Log all data transformations
- Add data integrity tests
- Implement optimistic locking for concurrent updates

### Escalation

- **If affecting > 10 loans:** Notify Jared
- **If affecting SSN data:** Immediate security review required
- **If root cause unknown:** Schedule team review meeting

---

## Post-Incident Procedures (All Scenarios)

### Post-Mortem Template

Create a new page for each incident with this structure:

**Incident Summary**

- Incident ID: INC-YYYY-MM-DD-###
- Severity: P0/P1/P2/P3
- Detected: [timestamp]
- Resolved: [timestamp]
- Duration: [minutes]
- Affected users: [number]

**Timeline**

- [Time] - Incident detected
- [Time] - Team notified
- [Time] - Investigation started
- [Time] - Root cause identified
- [Time] - Fix implemented
- [Time] - System verified healthy
- [Time] - Incident closed

**Root Cause**

- What happened?
- Why did it happen?
- Why wasn't it caught earlier?

**Impact Assessment**

- Number of loans affected
- Data accuracy impact
- User experience impact
- Revenue impact (if applicable)

**Resolution**

- What was done to resolve?
- Verification steps taken
- Data integrity confirmed?

**Action Items**

- [ ]  Prevention task 1 (Owner: X, Due: Y)
- [ ]  Monitoring improvement (Owner: X, Due: Y)
- [ ]  Documentation update (Owner: X, Due: Y)
- [ ]  Test coverage (Owner: X, Due: Y)

**Lessons Learned**

- What went well?
- What could be improved?
- What surprised us?

### Update Monitoring

After each incident, ensure monitoring covers the failure mode:

1. **Add new alerts** for detected issue
2. **Update health checks** to catch earlier
3. **Improve logging** for faster diagnosis
4. **Update this runbook** with lessons learned

### Update Constitution

If incident revealed gap in principles or process:

1. Propose constitution amendment
2. Document rationale
3. Update development workflow
4. Train team on changes

---

## Testing These Runbooks

**Quarterly Drill Schedule:**

- **Q1:** Arive API outage simulation (disable API key)
- **Q2:** Supabase connection loss (temporarily wrong connection string)
- **Q3:** Webhook failure (temporarily break endpoint)
- **Q4:** Data sync inconsistency (introduce test mismatch)

**Drill Procedure:**

1. Schedule drill during low-traffic time
2. Notify team this is a drill
3. Induce failure condition
4. Follow runbook exactly
5. Time each step
6. Document improvements needed
7. Update runbook

**Success Criteria:**

- Team can follow runbook without assistance
- Recovery time meets SLA
- No additional issues introduced
- Post-mortem completed within 48 hours

---

## Quick Reference: Emergency Commands

```bash
# Check system health
curl [https://your-domain.vercel.app/api/health](https://your-domain.vercel.app/api/health)

# Test Arive API
curl -X POST [https://api.arive.com/api/auth/login](https://api.arive.com/api/auth/login) \
  -H "X-API-KEY: $ARIVE_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"clientId":"$CLIENT_ID","secret":"$SECRET"}'

# Test Supabase connection
psql "$SUPABASE_CONNECTION_STRING" -c "SELECT 1;"

# Trigger manual reconciliation
curl -X POST [https://your-domain.vercel.app/api/jobs/reconcile](https://your-domain.vercel.app/api/jobs/reconcile) \
  -H "Authorization: Bearer $ADMIN_KEY"

# Check Inngest function status
curl [https://app.inngest.com/api/v1/functions/sync-loan-from-arive](https://app.inngest.com/api/v1/functions/sync-loan-from-arive) \
  -H "Authorization: Bearer $INNGEST_API_KEY"

# View recent sync logs
psql "$SUPABASE_CONNECTION_STRING" -c \
  "SELECT * FROM sync_logs ORDER BY created_at DESC LIMIT 10;"
```

---

**Last Updated:** 2025-10-02

**Next Review:** Quarterly or after each P0/P1 incident

**Owner:** Eldon Rey Bayacag