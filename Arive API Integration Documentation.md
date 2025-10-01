# Arive API Integration Documentation

# Arive API Integration Documentation

This document provides comprehensive technical documentation for integrating with the Arive API, including webhook contracts, reconciliation specifications, and data transformation mappings.

---

## API Overview

**Base URL:** [`https://api.arive.com`](https://api.arive.com)

**Authentication Method:** API Key + OAuth 2.0

**Rate Limits:**

- Authentication: 100 requests/minute
- Data retrieval: 1000 requests/minute
- Webhook delivery: No published limit

**Supported Regions:** US (Primary)

**API Version:** v1.0

**Documentation:** [https://135622.myarive.com/api-docs](https://135622.myarive.com/api-docs)

---

## Authentication

### Credentials

```bash
# Stored in Vercel environment variables
ARIVE_CLIENT_ID=4j9e6nkbi9s00l9kt5dcmo3dbo
ARIVE_SECRET_KEY=av8ecjntvjpn4eaf9sk9qfhrn81seo8ipnhf0q8vb3vchjk1ts5
ARIVE_API_KEY=eQQ6rFoyoS9xE1BiX9Vj4avCTE0vS2la9DZAmIrR
```

### Authentication Flow

**Step 1: Obtain Access Token**

```tsx
POST /api/auth/login
Headers:
  X-API-KEY: {ARIVE_API_KEY}
  Content-Type: application/json

Body:
{
  "clientId": "4j9e6nkbi9s00l9kt5dcmo3dbo",
  "secret": "av8ecjntvjpn4eaf9sk9qfhrn81seo8ipnhf0q8vb3vchjk1ts5",
  "apiKey": "eQQ6rFoyoS9xE1BiX9Vj4avCTE0vS2la9DZAmIrR"
}

Response: 200 OK
{
  "AccessToken": "eyJhbGci...",
  "ExpiresIn": 3600,
  "TokenType": "Bearer"
}
```

**Step 2: Use Access Token for API Calls**

```tsx
GET /api/loans/{id}
Headers:
  X-API-KEY: {ARIVE_API_KEY}
  Authorization: Bearer {AccessToken}
```

### Token Management

**Expiry:** 3600 seconds (1 hour)

**Refresh Strategy:**

- Cache token in memory with expiry timestamp
- Refresh 5 minutes before expiry
- Implement retry logic for 401 responses

**Implementation:**

```tsx
// lib/arive/client.ts
class AriveClient {
  private accessToken?: string;
  private tokenExpiry?: number;

  async getAccessToken(): Promise<string> {
    // Return cached token if still valid (with 5-minute buffer)
    if (this.accessToken && this.tokenExpiry && 
        
```

## Sync Mechanism: Scheduled Cron Jobs (No Webhooks)

**Important:** This system does NOT use Arive webhooks. Data synchronization is handled through:

1. **Scheduled cron jobs** via Inngest (daily at 2 AM)
2. **Manual sync triggers** for on-demand updates
3. **Weekly deep validation** for data integrity checks

**Why no webhooks:**

- Arive webhook infrastructure does not provide signature verification
- Simpler architecture with scheduled reconciliation
- More predictable sync timing and resource usage
- Easier to test and debug
- No webhook endpoint to secure or maintain

---

## Reconciliation Job Specifications

### Purpose

Ensure data consistency between Arive and our Supabase database by:

1. Detecting missed webhook events
2. Identifying data discrepancies
3. Backfilling missing data
4. Validating data integrity

### Schedule

**Primary:** Daily at 2:00 AM (low-traffic period)

**Backup:** On-demand via API endpoint

**Emergency:** Automatically triggered after extended webhook failures

### Reconciliation Algorithm

**Phase 1: Fetch All Loans from Arive**

```tsx
// Inngest function
export const reconcileAllLoans = inngest.createFunction(
  { 
    id: 'reconcile-all-loans',
    concurrency: 5 // Process 5 loans at a time
  },
  { cron: '0 2 * * *' }, // Daily at 2 AM
  async ({ step }) => {
    // Step 1: Get all loan IDs from Arive
    const ariveLoanIds = await [step.run](http://step.run)('fetch-arive-loan-ids', async () => {
      const loans = await ariveClient.getAllLoans();
      return [loans.map](http://loans.map)(loan => loan.ariveLoanId);
    });

    // Step 2: Get all loan IDs from Supabase
    const supabaseLoanIds = await [step.run](http://step.run)('fetch-supabase-loan-ids', async () => {
      const { data } = await supabase
        .from('loans')
        .select('arive_loan_id');
      return data?.map(loan => loan.arive_loan_id) || [];
    });

    // Step 3: Find discrepancies
    const missingInSupabase = ariveLoanIds.filter(
      id => !supabaseLoanIds.includes(id)
    );
    const extraInSupabase = supabaseLoanIds.filter(
      id => !ariveLoanIds.includes(id)
    );

    // Step 4: Sync missing loans
    await [step.run](http://step.run)('sync-missing-loans', async () => {
      for (const loanId of missingInSupabase) {
        await inngest.send({
          name: 'arive/loan.sync',
          data: { loanId, reason: 'reconciliation' }
        });
      }
    });

    // Step 5: Handle extra loans (archived or deleted in Arive)
    await [step.run](http://step.run)('handle-extra-loans', async () => {
      for (const loanId of extraInSupabase) {
        // Mark as archived in our system
        await supabase
          .from('loans')
          .update({ archived: true, archived_at: new Date().toISOString() })
          .eq('arive_loan_id', loanId);
      }
    });

    // Step 6: Verify data freshness for all loans
    await [step.run](http://step.run)('verify-data-freshness', async () => {
      const staleCutoff = new Date();
      staleCutoff.setHours(staleCutoff.getHours() - 48); // 48 hours

      const { data: staleLoans } = await supabase
        .from('loans')
        .select('arive_loan_id')
        .lt('updated_at', staleCutoff.toISOString())
        .eq('archived', false);

      for (const loan of staleLoans || []) {
        await inngest.send({
          name: 'arive/loan.sync',
          data: { loanId: loan.arive_loan_id, reason: 'stale_data' }
        });
      }
    });

    return {
      totalArive: ariveLoanIds.length,
      totalSupabase: supabaseLoanIds.length,
      missingInSupabase: missingInSupabase.length,
      extraInSupabase: extraInSupabase.length,
      staleLoans: staleLoans?.length || 0
    };
  }
);
```

**Phase 2: Deep Data Validation (Weekly)**

```tsx
export const deepReconciliation = inngest.createFunction(
  { id: 'deep-reconciliation' },
  { cron: '0 3 * * 0' }, // Weekly on Sunday at 3 AM
  async ({ step }) => {
    // Compare field-by-field for random sample of loans
    const { data: sampleLoans } = await supabase
      .from('loans')
      .select('arive_loan_id')
      .limit(100); // Sample 100 loans

    const discrepancies = [];

    for (const loan of sampleLoans || []) {
      const ariveData = await ariveClient.getLoan(loan.arive_loan_id);
      const { data: supabaseData } = await supabase
        .from('loans')
        .select('*')
        .eq('arive_loan_id', loan.arive_loan_id)
        .single();

      // Compare critical fields
      const fieldsToCompare = [
        'loan_purpose',
        'base_loan_amount',
        'current_stage',
        'originator_email'
      ];

      for (const field of fieldsToCompare) {
        if (ariveData[field] !== supabaseData[field]) {
          discrepancies.push({
            loanId: loan.arive_loan_id,
            field,
            ariveValue: ariveData[field],
            supabaseValue: supabaseData[field]
          });
        }
      }
    }

    // Alert if discrepancies found
    if (discrepancies.length > 0) {
      await sendSlackAlert({
        channel: '#ai-testing',
        message: `⚠️ Deep reconciliation found ${discrepancies.length} discrepancies`,
        details: discrepancies
      });
    }

    return { sampledLoans: sampleLoans?.length, discrepancies: discrepancies.length };
  }
);
```

### Reconciliation Metrics

Log all reconciliation runs to a dedicated table:

```sql
CREATE TABLE reconciliation_runs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  started_at TIMESTAMPTZ NOT NULL,
  completed_at TIMESTAMPTZ,
  status TEXT NOT NULL, -- running, completed, failed
  total_arive_loans INT,
  total_supabase_loans INT,
  missing_in_supabase INT,
  extra_in_supabase INT,
  stale_loans INT,
  errors JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);
```

### Manual Reconciliation API

```tsx
// app/api/jobs/reconcile/route.ts
export async function POST(request: Request) {
  // Verify admin authentication
  const authHeader = request.headers.get('authorization');
  if (!isValidAdminToken(authHeader)) {
    return Response.json({ error: 'Unauthorized' }, { status: 401 });
  }

  // Trigger reconciliation
  const eventId = await inngest.send({
    name: 'reconcile/trigger',
    data: { 
      triggeredBy: 'manual',
      triggeredAt: new Date().toISOString()
    }
  });

  return Response.json({
    message: 'Reconciliation triggered',
    eventId,
    status: 'running'
  });
}
```

---

## Data Transformation Mapping

### Arive → Supabase Field Mappings

**Loans Table:**

| Arive API Field | Supabase Column | Transform | Notes |
| --- | --- | --- | --- |
| `ariveLoanId` | `arive_loan_id` | Direct | Primary key |
| `sysGUID` | `sys_guid` | Direct | Unique identifier |
| `crmReferenceId` | `crm_reference_id` | Direct | May be null |
| `loanPurpose` | `loan_purpose` | Direct | Purchase/Refinance |
| `refinanceType` | `refinance_type` | Direct | May be null |
| `mortgageType` | `mortgage_type` | Direct | Conventional/VA/FHA/etc |
| `baseLoanAmount` | `base_loan_amount` | `parseFloat()` | Convert to number |
| `purchasePriceOrEstimatedValue` | `purchase_price_or_estimated_value` | `parseFloat()` | Convert to number |
| `estimatedFICO` | `estimated_fico` | Direct | String (may contain ranges) |
| `currentInterestRateRefi` | `current_interest_rate_refi` | `parseFloat()` | Convert to number |
| `propertyType` | `property_type` | Direct | Enum value |
| `propertyUsageType` | `property_usage_type` | Direct | PrimaryResidence/Investment/SecondHome |
| `originatorEmail` | `originator_email` | `toLowerCase()` | Normalize email |
| `deepLinkURL` | `deep_link_url` | Direct | Link to Arive UI |
| `createDateTime` | `created_at` | ISO 8601 | Parse date |
| (current stage from stages array) | `current_stage` | Derived | Find stage with `current: true` |

**Borrowers Table:**

| Arive API Field | Supabase Column | Transform | Notes |
| --- | --- | --- | --- |
| `applicantType` | `applicant_type` | Direct | Borrower/CoBorrower |
| `borrowerPairLoanAppSequence` | `borrower_pair_loan_app_sequence` | Direct | 1003 number |
| `firstName` | `first_name` | `trim()` | Remove whitespace |
| `middleName` | `middle_name` | `trim()` | May be null |
| `lastName` | `last_name` | `trim()` | Remove whitespace |
| `suffix` | `suffix` | Direct | May be null |
| `nickName` | `nick_name` | Direct | May be null |
| `birthDate` | `birth_date` | Date | Parse YYYY-MM-DD |
| `emailAddressText` | `email` | `toLowerCase()` | Normalize email |
| `mobilePhone10digit` | `mobile_phone` | Format | Add dashes: XXX-XXX-XXXX |
| `homePhone10digit` | `home_phone` | Format | Add dashes: XXX-XXX-XXXX |
| N/A (not in API) | `ssn` | null | Manual entry required |
| `currentEmployment` | `current_employment` | Direct | Employed/Not Employed/Self Employed |
| `totalMonthlyIncome` | `total_monthly_income` | `parseFloat()` | Convert to number |
| `militaryServiceType` | `military_service_type` | Direct | May be null |
| `maritalStatusType` | `marital_status_type` | Direct | Married/Unmarried/Separated |
| `residencyType` | `residency_type` | Direct | USCitizen/etc |
| `dependentCount` | `dependent_count` | `parseInt()` | Convert to integer |
| `dependentsAgesDesc` | `dependents_ages_desc` | Direct | Comma-separated string |
| `firstTimeHomeBuyer` | `first_time_homebuyer` | Direct | Boolean |
| `languagePreference` | `language_preference` | Direct | May be null |
| `defaultPast7years` | `default_past_7years` | Direct | NO/BANKRUPTCY/FORECLOSURE/BOTH |

**Properties Table:**

| Arive API Field (subjectProperty) | Supabase Column | Transform | Notes |
| --- | --- | --- | --- |
| `addressLineText` | `address_line_text` | `trim()` | Street address |
| `addressUnitIdentifier` | `address_unit_identifier` | Direct | Unit/Apt number |
| `city` | `city` | `trim()` | City name |
| `county` | `county` | `trim()` | County name |
| `postalCode` | `postal_code` | Direct | ZIP code |
| `state` | `state` | `toUpperCase()` | Two-letter state code |
| `subjectTBDIndicator` | `subject_tbd_indicator` | Direct | Boolean |

### Transformation Functions

**Loan Transformer:**

```tsx
// lib/transformers/arive-to-supabase.ts

export interface AriveLoan {
  ariveLoanId: number;
  sysGUID: string;
  loanPurpose: 'Purchase' | 'Refinance';
  baseLoanAmount: number;
  originatorEmail: string;
  loanStages: Array<{
    stage: string;
    stageDate: string;
    current: boolean;
  }>;
  // ... other fields
}

export interface SupabaseLoan {
  arive_loan_id: number;
  sys_guid: string;
  loan_purpose: string;
  base_loan_amount: number;
  originator_email: string;
  current_stage: string;
  // ... other fields
}

export function transformLoanData(ariveLoan: AriveLoan): SupabaseLoan {
  // Find current stage
  const currentStage = ariveLoan.loanStages?.find(s => s.current);

  return {
    arive_loan_id: ariveLoan.ariveLoanId,
    sys_guid: ariveLoan.sysGUID,
    crm_reference_id: ariveLoan.crmReferenceId || null,
    loan_purpose: ariveLoan.loanPurpose,
    refinance_type: ariveLoan.refinanceType || null,
    mortgage_type: ariveLoan.mortgageType || null,
    base_loan_amount: parseFloat(String(ariveLoan.baseLoanAmount || 0)),
    purchase_price_or_estimated_value: parseFloat(
      String(ariveLoan.purchasePriceOrEstimatedValue || 0)
    ),
    estimated_fico: ariveLoan.estimatedFICO || null,
    current_interest_rate_refi: ariveLoan.currentInterestRateRefi 
      ? parseFloat(String(ariveLoan.currentInterestRateRefi))
      : null,
    property_type: ariveLoan.propertyType || null,
    property_usage_type: ariveLoan.propertyUsageType || null,
    originator_email: ariveLoan.originatorEmail.toLowerCase().trim(),
    current_stage: currentStage?.stage || 'APPLICATION_INTAKE',
    deep_link_url: ariveLoan.deepLinkURL || null,
    created_at: ariveLoan.createDateTime || new Date().toISOString(),
    updated_at: new Date().toISOString()
  };
}
```

**Borrower Transformer:**

```tsx
export function transformBorrowerData(
  ariveBorrower: AriveBorrower, 
  loanId: number
): SupabaseBorrower {
  return {
    id: undefined, // Generated by database
    loan_id: loanId,
    applicant_type: ariveBorrower.applicantType,
    borrower_pair_loan_app_sequence: ariveBorrower.borrowerPairLoanAppSequence,
    first_name: ariveBorrower.firstName.trim(),
    middle_name: ariveBorrower.middleName?.trim() || null,
    last_name: ariveBorrower.lastName.trim(),
    suffix: ariveBorrower.suffix || null,
    nick_name: ariveBorrower.nickName || null,
    birth_date: ariveBorrower.birthDate || null,
    email: ariveBorrower.emailAddressText.toLowerCase().trim(),
    mobile_phone: formatPhoneNumber(ariveBorrower.mobilePhone10digit),
    home_phone: formatPhoneNumber(ariveBorrower.homePhone10digit),
    ssn: null, // API doesn't provide - manual entry required
    current_employment: ariveBorrower.currentEmployment || null,
    total_monthly_income: ariveBorrower.totalMonthlyIncome 
      ? parseFloat(String(ariveBorrower.totalMonthlyIncome))
      : null,
    military_service_type: ariveBorrower.militaryServiceType || null,
    marital_status_type: ariveBorrower.maritalStatusType || null,
    residency_type: ariveBorrower.residencyType || null,
    dependent_count: ariveBorrower.dependentCount || 0,
    dependents_ages_desc: ariveBorrower.dependentsAgesDesc || null,
    first_time_homebuyer: ariveBorrower.firstTimeHomeBuyer || false,
    language_preference: ariveBorrower.languagePreference || null,
    default_past_7years: ariveBorrower.defaultPast7years || 'NO',
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString()
  };
}

function formatPhoneNumber(phone: string | null | undefined): string | null {
  if (!phone) return null;
  const digits = phone.replace(/\D/g, '');
  if (digits.length !== 10) return phone; // Return as-is if invalid
  return `${digits.slice(0, 3)}-${digits.slice(3, 6)}-${digits.slice(6)}`;
}
```

**Property Transformer:**

```tsx
export function transformPropertyData(
  ariveProperty: AriveProperty,
  loanId: number
): SupabaseProperty {
  return {
    id: undefined, // Generated by database
    loan_id: loanId,
    address_line_text: ariveProperty.addressLineText?.trim() || null,
    address_unit_identifier: ariveProperty.addressUnitIdentifier || null,
    city: [ariveProperty.city](http://ariveProperty.city)?.trim() || null,
    county: ariveProperty.county?.trim() || null,
    postal_code: ariveProperty.postalCode || null,
    state: ariveProperty.state?.toUpperCase() || null,
    subject_tbd_indicator: ariveProperty.subjectTBDIndicator || false,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString()
  };
}
```

### Data Validation Rules

**Before inserting/updating in Supabase:**

```tsx
function validateLoanData(loan: SupabaseLoan): ValidationResult {
  const errors: string[] = [];

  // Required fields
  if (!loan.arive_loan_id) errors.push('arive_loan_id is required');
  if (!loan.sys_guid) errors.push('sys_guid is required');
  if (![loan.loan](http://loan.loan)_purpose) errors.push('loan_purpose is required');
  if (!loan.originator_email) errors.push('originator_email is required');

  // Email format
  if (loan.originator_email && !isValidEmail(loan.originator_email)) {
    errors.push('originator_email is invalid');
  }

  // Numeric ranges
  if (loan.base_loan_amount !== null && loan.base_loan_amount < 0) {
    errors.push('base_loan_amount must be >= 0');
  }

  // Enum values
  const validLoanPurposes = ['Purchase', 'Refinance'];
  if (!validLoanPurposes.includes([loan.loan](http://loan.loan)_purpose)) {
    errors.push(`loan_purpose must be one of: ${validLoanPurposes.join(', ')}`);
  }

  return {
    valid: errors.length === 0,
    errors
  };
}
```

### Handling Missing/Null Fields

**Strategy:**

1. **Required fields:** Throw error if missing (block sync)
2. **Optional fields:** Set to `null` in database
3. **Numeric fields:** Set to `0` or `null` depending on semantics
4. **Boolean fields:** Set to `false` if missing
5. **Date fields:** Set to `null` if missing (don't use placeholder dates)

**Example:**

```tsx
// ❌ Bad - Using placeholder dates
const birthDate = ariveBorrower.birthDate || '1900-01-01';

// ✅ Good - Using null for missing data
const birthDate = ariveBorrower.birthDate || null;
```

---

## Error Handling & Retry Logic

### Arive API Error Responses

**401 Unauthorized:**

- Token expired
- Action: Refresh token and retry once

**404 Not Found:**

- Loan doesn't exist (may have been deleted)
- Action: Mark as archived in our system

**429 Too Many Requests:**

- Rate limit exceeded
- Action: Exponential backoff (start with 5s delay)

**500/502/503 Server Error:**

- Arive infrastructure issue
- Action: Retry with exponential backoff (max 3 retries)

### Retry Configuration

```tsx
// Inngest function with retry logic
export const syncLoanFromArive = inngest.createFunction(
  { 
    id: 'sync-loan-from-arive',
    retries: 3,
    onFailure: async ({ error, event, step }) => {
      // Log failure
      await supabase
        .from('sync_logs')
        .insert({
          loan_id: [event.data](http://event.data).loanId,
          status: 'failed',
          error_message: error.message,
          retries_exhausted: true,
          created_at: new Date().toISOString()
        });

      // Alert on Slack if critical
      if ([event.data](http://event.data).loanId) {
        await sendSlackAlert({
          channel: '#ai-testing',
          message: `❌ Failed to sync loan ${[event.data](http://event.data).loanId} after 3 retries`,
          error: error.message
        });
      }
    }
  },
  { event: 'arive/loan.sync' },
  async ({ event, step }) => {
    // Sync logic here
  }
);
```

---

## Monitoring & Logging

### Sync Logs Table

```sql
CREATE TABLE sync_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  loan_id BIGINT,
  operation TEXT NOT NULL, -- fetch, insert, update
  status TEXT NOT NULL, -- success, failed, retrying
  error_message TEXT,
  duration_ms INT,
  retries INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_sync_logs_loan_id ON sync_logs(loan_id);
CREATE INDEX idx_sync_logs_status ON sync_logs(status);
CREATE INDEX idx_sync_logs_created_at ON sync_logs(created_at);
```

### Metrics to Track

1. **Webhook delivery rate:** % of webhooks successfully processed
2. **Sync latency:** Time from webhook received to data in Supabase
3. **Reconciliation drift:** Number of loans out of sync during daily recon
4. **API error rate:** % of Arive API calls that fail
5. **Data freshness:** Average age of loan data in our system

---

**Last Updated:** 2025-10-02

**Version:** 1.0.0

**Owner:** Eldon Rey Bayacag