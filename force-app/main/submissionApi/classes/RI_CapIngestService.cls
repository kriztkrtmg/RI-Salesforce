/**
 * @description Orchestrates the synchronous portion of a Submission API ingest:
 *              validates the payload, computes a natural-key hash to enforce
 *              idempotency, upserts Account + Contacts, persists the underwriting
 *              block (if present), creates the Submission__c envelope, schedules
 *              an outbound webhook callback (if requested), and enqueues one
 *              RI_CapPolicyQueueable per policy.
 *
 *              Schema v2: identity is the Salesforce Submission__c.Id. POST is
 *              idempotent — same logical input (same natural-key hash) returns
 *              the existing record without modification. To modify a submission
 *              callers use PATCH /api/v2/cap/submissions/{salesforceId}.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.CognitiveComplexity')
public without sharing class RI_CapIngestService {
    public static final String SOURCE_CREATION = 'Submission API';
    // VRNA__Policy__c.Creation_Source__c is a restricted picklist that does not yet include
    // a "Submission API" value, so reuse 'Wholesale' until the picklist is extended.
    public static final String POLICY_CREATION_SOURCE = 'Wholesale';

    // Transaction-scoped flag set by prepareExternalIds so upsertAccount can
    // tell whether the accountId was caller-supplied, natural-key-matched, or
    // server-generated. Reset at the top of every ingest() call.
    @TestVisible
    private static String accountIdMatchSource;

    // When natural-key dedupe finds an existing account, we capture its Salesforce
    // Id here so upsertAccount can do an update-by-Id (server-owned identity) instead
    // of an upsert-by-external-id. Reset at the top of every ingest() call.
    @TestVisible
    private static Id matchedAccountSfId;

    private static final Map<String, Set<String>> ACTIVE_PICKLIST_CACHE = new Map<String, Set<String>>();

    private static Boolean isActivePicklistValue(Schema.SObjectField field, String value) {
        if (String.isBlank(value) || field == null) {
            return false;
        }
        String cacheKey = String.valueOf(field);
        Set<String> values = ACTIVE_PICKLIST_CACHE.get(cacheKey);
        if (values == null) {
            values = new Set<String>();
            for (Schema.PicklistEntry entry : field.getDescribe().getPicklistValues()) {
                if (entry.isActive()) {
                    values.add(entry.getValue());
                }
            }
            ACTIVE_PICKLIST_CACHE.put(cacheKey, values);
        }
        return values.contains(value);
    }

    /**
     * @description Ingests a submission. Idempotent on (source, agentCode,
     *              account.email, contact emails, policy fingerprints) — same
     *              logical input returns the same Submission__c.Id.
     * @param dto The deserialized submission payload
     * @param rawPayload The original JSON body (staged on Submission__c.Raw_Payload_JSON__c for audit)
     * @return A result map with submissionId (SF Id), accountId, contactIds, status, idempotent flag
     */
    public static Map<String, Object> ingest(RI_CapDTO dto, String rawPayload) {
        accountIdMatchSource = null; // reset transaction-scoped flag
        matchedAccountSfId = null;
        RI_CapApiValidator.validate(dto);

        // Canonicalize phone numbers on the DTO so every downstream consumer —
        // natural-key hash, dedupe lookup, Account/Contact insert — sees the
        // same form. Without this, `+13035550199` would dedupe-lookup as itself
        // but insert as `3035550199`, causing every retry to create a duplicate.
        normalizeDtoPhones(dto);

        // Compute the natural-key hash up-front. Same hash = same logical submission.
        String naturalKeyHash = RI_CapNaturalKeyHasher.hash(dto);

        // Idempotency: if a submission with this exact hash exists, return it
        // unmodified. Callers wanting to update should use PATCH /submissions/{id}.
        Submission__c existing = findEnvelopeByNaturalKey(naturalKeyHash);
        if (existing != null) {
            Logger.info(
                'Submission idempotent match for hash=' + naturalKeyHash + '; returning existing Id ' + existing.Id
            );
            return buildIdempotentResult(existing, dto);
        }

        // Phase 5 (ADR-009): scan envelope for in-request duplicates by natural
        // key. Same-VIN vehicles, same-license drivers, same-email contacts all
        // fail-fast with DUPLICATE_IN_REQUEST. Runs before id generation so
        // structured errors point at user-supplied data.
        if (RI_CapDuplicateDetector.isEnabled()) {
            RI_CapDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
        }

        // Phase 4: backfill any caller-omitted external ids for child entities
        // (account/contact/policy/driver/vehicle/coverage/etc) so the
        // queueables and downstream stages see fully-populated identifiers.
        prepareExternalIds(dto);

        Savepoint sp = Database.setSavepoint();
        try {
            RI_CapDuplicateDetector.DuplicateSummary dupSummary = new RI_CapDuplicateDetector.DuplicateSummary();
            Account account = upsertAccount(dto, dupSummary);
            List<Contact> contacts = upsertContacts(dto, account.Id, dupSummary);

            // Persist the underwriting block as an Underwriting_Disclosure__c
            // anchor + N Underwriting_Attribute__c children. Returns null when
            // the caller omitted the underwriting block.
            Id underwritingId = RI_CapUnderwritingService.persist(dto.underwriting, account.Id);

            Submission__c envelope = insertEnvelope(dto, rawPayload, naturalKeyHash, account.Id, underwritingId);

            // Schedule outbound webhook callback (no-op when callbackUrl is blank).
            // schema v2: callbackUrl lives inside the submission block.
            // Event type is SUBMISSION.CREATE for the POST path; RI_CallbackService
            // resolves the Submission adapter via the parent Id's SObject prefix
            // and back-links the auto-numbered Name onto Submission__c.Callback_Name__c.
            String callbackUrl = (dto.submission == null) ? null : dto.submission.callbackUrl;
            if (String.isNotBlank(callbackUrl)) {
                RI_CallbackService.schedule(RI_CallbackEvents.SUBMISSION_CREATED, envelope.Id, callbackUrl);
            }

            List<Id> jobIds = enqueuePolicyJobs(dto, account.Id, envelope.Id);

            Map<String, Object> result = new Map<String, Object>();
            result.put('submissionId', envelope.Id);
            result.put('accountId', account.Id);
            result.put('underwritingId', underwritingId);
            result.put('contactIds', collectIds(contacts));
            if (lastContactOutcomes != null && !lastContactOutcomes.isEmpty()) {
                result.put('contactOutcomes', lastContactOutcomes);
            }
            result.put('policyJobIds', jobIds);
            result.put('status', envelope.Status__c);
            result.put('idempotent', false);
            return result;
        } catch (RI_CapValidationException ve) {
            Database.rollback(sp);
            Logger.error('Submission ingest validation failure: ' + ve.getMessage());
            throw ve;
        } catch (RI_MissingParamException e) {
            Database.rollback(sp);
            Logger.error('Submission ingest validation failure: ' + e.getMessage());
            throw e;
        } catch (DmlException dml) {
            // A DML failure here is a caller-input problem (validation rule
            // rejection, REQUIRED_FIELD_MISSING, FIELD_INTEGRITY_EXCEPTION,
            // etc.) — not a server bug. Surface as a structured 400 instead
            // of leaking a 500 with the Apex stack.
            Database.rollback(sp);
            Logger.error('Submission ingest DML failure: ' + dml.getMessage());
            throw toValidationException(dml);
        } catch (Exception e) {
            Database.rollback(sp);
            Logger.error('Submission ingest failure: ' + e.getMessage());
            throw new CalloutException('Submission ingest failed: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    // Convert a DmlException into a structured RI_CapValidationException so the
    // REST layer surfaces it as 400 with an `errors[]` envelope instead of 500.
    // Each DML row failure becomes one ValidationError carrying the SF
    // StatusCode (e.g. FIELD_CUSTOM_VALIDATION_EXCEPTION), the raw DB message,
    // and the SObject field name(s) the failure cited.
    @TestVisible
    private static RI_CapValidationException toValidationException(DmlException dml) {
        List<RI_CapValidationException.ValidationError> errs = new List<RI_CapValidationException.ValidationError>();
        Integer count = dml.getNumDml();
        if (count == 0) {
            errs.add(new RI_CapValidationException.ValidationError('DML_ERROR', dml.getMessage(), new List<String>()));
        } else {
            for (Integer i = 0; i < count; i++) {
                String code = String.valueOf(dml.getDmlStatusCode(i));
                String msg = dml.getDmlMessage(i);
                List<String> fields = new List<String>();
                String[] dmlFields = dml.getDmlFieldNames(i);
                if (dmlFields != null) {
                    for (String f : dmlFields) {
                        fields.add(f);
                    }
                }
                errs.add(new RI_CapValidationException.ValidationError(code, msg, fields));
            }
        }
        return new RI_CapValidationException(errs);
    }

    /**
     * @description Backfills server-generated external ids on every entity in
     *              the envelope where the caller omitted one. Mutates the
     *              passed DTO in-place so downstream stages (Queueable, GET
     *              replay) see consistent ids. Per ADR-008.
     */
    @TestVisible
    private static void prepareExternalIds(RI_CapDTO dto) {
        if (dto == null) {
            return;
        }
        if (dto.account != null) {
            // Server owns identity. Any caller-supplied accountId is discarded.
            // No `Legacy_*Id__c` is written for new CAP-created records —
            // Salesforce Id is the sole identifier on the public contract.
            // Replay safety lives on the Submission__c envelope (submissionId);
            // record matching uses natural-key dedupe (email + phone + name).
            Boolean callerSupplied = String.isNotBlank(dto.account.accountId);
            dto.account.accountId = null;
            if (RI_CapDuplicateDetector.isEnabled()) {
                Account match = RI_CapDuplicateDetector.matchAccountByNaturalKey(dto.account);
                if (match != null && match.Id != null) {
                    matchedAccountSfId = match.Id;
                    accountIdMatchSource = 'email_phone';
                }
            }
            if (matchedAccountSfId == null) {
                accountIdMatchSource = callerSupplied ? 'new_caller_id_ignored' : 'new';
            }
        }
        // Caller-supplied contactId / policyId / driverId / vehicleId / coverageId
        // / locationId / beneficiaryId are blanked out and never restored. The
        // server creates fresh records on every ingest; Salesforce Id is what the
        // GET response surfaces. Plain `insert` is used at the upsert sites.
        if (dto.contacts != null) {
            for (RI_CapDTO.ContactDTO c : dto.contacts) {
                if (c == null) {
                    continue;
                }
                c.contactId = null;
            }
        }
        if (dto.policies != null) {
            for (RI_CapPolicyDTO.PolicyDTO p : dto.policies) {
                prepareExternalIdsForPolicy(p);
            }
        }
    }

    private static void prepareExternalIdsForPolicy(RI_CapPolicyDTO.PolicyDTO p) {
        if (p == null) {
            return;
        }
        p.policyId = null;
        if (p.drivers != null) {
            for (RI_CapPolicyDTO.Driver d : p.drivers) {
                if (d == null) {
                    continue;
                }
                d.driverId = null;
            }
        }
        if (p.vehicles != null) {
            for (RI_CapPolicyDTO.Vehicle v : p.vehicles) {
                if (v == null) {
                    continue;
                }
                v.vehicleId = null;
            }
        }
        if (p.coverages != null) {
            for (RI_CapPolicyDTO.Coverage c : p.coverages) {
                if (c == null) {
                    continue;
                }
                c.coverageId = null;
            }
        }
        if (p.locations != null) {
            for (RI_CapPolicyDTO.Location l : p.locations) {
                if (l == null) {
                    continue;
                }
                l.locationId = null;
            }
        }
        if (p.beneficiaries != null) {
            for (RI_CapPolicyDTO.Beneficiary b : p.beneficiaries) {
                if (b == null) {
                    continue;
                }
                b.beneficiaryId = null;
            }
        }
    }

    private static Submission__c findEnvelopeByNaturalKey(String naturalKeyHash) {
        if (String.isBlank(naturalKeyHash)) {
            return null;
        }
        List<Submission__c> found = [
            SELECT Id, Natural_Key_Hash__c, Status__c, Policy_Outcomes_JSON__c, Account__c, Underwriting__c
            FROM Submission__c
            WHERE Natural_Key_Hash__c = :naturalKeyHash
            LIMIT 1
        ];
        return found.isEmpty() ? null : found[0];
    }

    private static Map<String, Object> buildIdempotentResult(Submission__c envelope, RI_CapDTO dto) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('submissionId', envelope.Id);
        result.put('accountId', envelope.Account__c);
        result.put('underwritingId', envelope.Underwriting__c);
        result.put('status', envelope.Status__c);
        result.put('idempotent', true);

        // Parse stored outcomes; identify entries that previously failed (policyId
        // is null OR status is "failed"). Idempotency preserves *completed* work,
        // not locked-in failures — so re-enqueue the failed policies using the
        // current DTO (same as stored by definition of natural-key match), clear
        // the stale failures from Policy_Outcomes_JSON__c, and report the retry
        // in the response. Successful entries (with a real policyId) stay as-is.
        List<Object> outcomes = parseOutcomes(envelope.Policy_Outcomes_JSON__c);
        List<Integer> failedIndices = new List<Integer>();
        List<Object> kept = new List<Object>();
        for (Object entry : outcomes) {
            if (!(entry instanceof Map<String, Object>)) {
                kept.add(entry);
                continue;
            }
            Map<String, Object> m = (Map<String, Object>) entry;
            Object pid = m.get('policyId');
            Object status = m.get('status');
            Boolean isFailed = (pid == null) || ('failed'.equalsIgnoreCase(String.valueOf(status)));
            if (isFailed && m.get('policyIndex') instanceof Integer) {
                failedIndices.add((Integer) m.get('policyIndex'));
            } else {
                kept.add(entry);
            }
        }

        if (!failedIndices.isEmpty() && dto != null && dto.policies != null) {
            // Clear stale failures from the envelope so the queueable's append
            // path writes fresh outcomes on retry. Also reset Status__c to
            // 'processing' so the immediate response doesn't echo the stale
            // terminal status the queueable wrote on the prior failed run —
            // the new queueable will update Status__c via finalizeEnvelope
            // when the retry completes.
            envelope.Policy_Outcomes_JSON__c = JSON.serialize(kept);
            envelope.Status__c = 'processing';
            Database.update(envelope, false);

            List<Id> retryJobIds = enqueuePolicyJobsByIndex(dto, envelope.Account__c, envelope.Id, failedIndices);
            // Override the result's status field so the response reflects the
            // re-enqueued state instead of the just-overwritten stale value.
            result.put('status', 'processing');
            result.put('policyJobIds', retryJobIds);
            result.put('retriedPolicyIndices', failedIndices);
            result.put('policies', kept);
            Logger.info(
                'Idempotent retry: re-enqueued ' +
                    failedIndices.size() +
                    ' previously-failed polic(y|ies) on submission ' +
                    envelope.Id
            );
        } else {
            result.put('policies', outcomes);
        }
        return result;
    }

    private static List<Object> parseOutcomes(String outcomesJson) {
        if (String.isBlank(outcomesJson)) {
            return new List<Object>();
        }
        try {
            Object parsed = JSON.deserializeUntyped(outcomesJson);
            return parsed instanceof List<Object> ? (List<Object>) parsed : new List<Object>();
        } catch (Exception ignored) {
            return new List<Object>();
        }
    }

    private static List<Id> enqueuePolicyJobsByIndex(
        RI_CapDTO dto,
        Id accountId,
        Id envelopeId,
        List<Integer> indices
    ) {
        List<Id> jobIds = new List<Id>();
        Integer total = dto.policies.size();
        Integer maxIdx = -1;
        for (Integer i : indices) {
            if (i > maxIdx) {
                maxIdx = i;
            }
        }
        for (Integer i : indices) {
            if (i < 0 || i >= total) {
                continue;
            }
            Boolean isLast = (i == maxIdx);
            jobIds.add(
                System.enqueueJob(
                    new RI_CapPolicyQueueable(dto.policies[i], i, total, accountId, envelopeId, envelopeId, isLast)
                )
            );
        }
        return jobIds;
    }

    private static Account upsertAccount(RI_CapDTO dto, RI_CapDuplicateDetector.DuplicateSummary dupSummary) {
        RI_CapDTO.AccountDTO a = dto.account;
        // accountIdMatchSource is set by prepareExternalIds and tells us whether the
        // account already exists (natural-key match) or is brand new.
        String matchedBy = String.isBlank(accountIdMatchSource) ? 'new' : accountIdMatchSource;

        Account acct = new Account();
        if (matchedAccountSfId != null) {
            // Natural-key matched an existing account. Update by Salesforce Id.
            acct.Id = matchedAccountSfId;
        }
        applyAccountFields(acct, a, dto.business);
        String outcome;
        if (acct.Id == null) {
            Database.insert(acct, true);
            outcome = 'created';
        } else {
            Database.update(acct, true);
            outcome = 'reused';
        }
        dupSummary.account = new RI_CapDuplicateDetector.ObjectMatchOutcome(acct.Id, outcome, matchedBy);
        return acct;
    }

    public static void applyAccountFields(Account acct, RI_CapDTO.AccountDTO a, RI_CapDTO.BusinessDTO biz) {
        Boolean isCommercial = a.type == 'commercial';
        // Pin Account RecordType explicitly so the upsert works for users that have no
        // profile-level default (e.g. the least-privilege CAP integration user). Without
        // this, an insert errors with CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY (record type missing).
        String acctRtDev = isCommercial ? 'Business_Account_Customer' : 'Individual_Account_Customer';
        Id acctRtId = UTILS_RecordTypeCache.getRecordTypeId('Account', acctRtDev);
        if (acctRtId != null) {
            acct.RecordTypeId = acctRtId;
        }
        String displayName;
        if (isCommercial && biz != null && String.isNotBlank(biz.legalName)) {
            displayName = biz.legalName;
        } else {
            displayName = buildPersonName(a.firstName, a.middleName, a.lastName);
        }
        acct.Name = displayName;
        acct.VRNA__First_Name__c = a.firstName;
        acct.VRNA__Last_Name__c = a.lastName;
        acct.VRNA__Email__c = a.email;
        acct.Phone = normalizePhone(a.phone);
        if (String.isNotBlank(a.mobilePhone)) {
            acct.VRNA__Cell_Phone__c = normalizePhone(a.mobilePhone);
        }
        // Creation_Source__c is a restricted picklist with RecordType-specific filters;
        // "Wholesale" is excluded on the Customer RTs in some orgs. The Apex picklist
        // describe doesn't expose RT-filtering, so we can't reliably guard here. Leave
        // unset and let org-side automation (Flow/process) populate if needed.
        if (String.isNotBlank(a.agency)) {
            acct.Agency__c = a.agency;
        }
        if (String.isNotBlank(a.branch)) {
            acct.Branch__c = a.branch;
        }
        if (String.isNotBlank(a.referralSource)) {
            acct.VRNA__Referral_Source__c = a.referralSource;
        }
        applyAccountAddresses(acct, a);
        if (isCommercial && biz != null) {
            applyBusinessFields(acct, biz);
        }
    }

    private static void applyAccountAddresses(Account acct, RI_CapDTO.AccountDTO a) {
        // physicalAddress is the canonical insured-location source (validator
        // enforces presence). mailingAddress remains accepted as a back-compat
        // fallback for callers still on the prior contract. Whichever lands
        // is persisted onto Account.Shipping* — the Salesforce-side Shipping
        // address is treated as the customer's physical/mailing location per
        // the long-standing project convention.
        RI_CapDTO.Address physical = a.physicalAddress != null ? a.physicalAddress : a.mailingAddress;
        if (physical != null) {
            acct.ShippingStreet = physical.street;
            acct.ShippingCity = physical.city;
            acct.ShippingPostalCode = physical.postalCode;
            // Org uses State/Country picklists (DCL); populate both code and name fields
            // so the platform can resolve the entry. Invalid codes land on the *Code field
            // and the platform retains them verbatim.
            if (String.isNotBlank(physical.state)) {
                acct.ShippingStateCode = physical.state;
            }
            if (String.isNotBlank(physical.country)) {
                acct.ShippingCountryCode = physical.country;
            }
            // Optional county — only persisted for the primary address (no
            // dedicated billing-county field on Account).
            if (String.isNotBlank(physical.county)) {
                acct.Mailing_County__c = physical.county;
            }
        }
        RI_CapDTO.Address billing = resolveBillingAddress(a);
        if (billing != null) {
            acct.BillingStreet = billing.street;
            acct.BillingCity = billing.city;
            acct.BillingPostalCode = billing.postalCode;
            if (String.isNotBlank(billing.state)) {
                acct.BillingStateCode = billing.state;
            }
            if (String.isNotBlank(billing.country)) {
                acct.BillingCountryCode = billing.country;
            }
        }
    }

    private static RI_CapDTO.Address resolveBillingAddress(RI_CapDTO.AccountDTO a) {
        if (a.billingAddress != null && a.billingAddress.sameAsMailing != true) {
            return a.billingAddress;
        }
        // billing.sameAsMailing (or absent billing) falls back to the canonical
        // account address — prefer physicalAddress, fall back to mailingAddress
        // for back-compat callers.
        return a.physicalAddress != null ? a.physicalAddress : a.mailingAddress;
    }

    private static void applyBusinessFields(Account acct, RI_CapDTO.BusinessDTO biz) {
        acct.VRNA__D_B_A__c = biz.dba;
        acct.VRNA__Federal_TaxID__c = biz.fein;
        if (String.isNotBlank(biz.entityType)) {
            acct.VRNA__Organization_Type__c = biz.entityType;
        }
        if (biz.annualRevenue != null) {
            acct.AnnualRevenue = biz.annualRevenue;
        }
        if (String.isNotBlank(biz.website)) {
            acct.Website = biz.website;
        }
        if (
            String.isNotBlank(biz.industryDescription) &&
            isActivePicklistValue(Account.Industry, biz.industryDescription)
        ) {
            acct.Industry = biz.industryDescription;
        }
        if (String.isNotBlank(biz.dotNumber)) {
            acct.DOT_Number__c = biz.dotNumber;
        }
        if (String.isNotBlank(biz.mcNumber)) {
            acct.MC_Number__c = biz.mcNumber;
        }
        // Wire schema splits employees into fullTime + partTime, but the managed
        // Account.VRNA__Number_of_Employees__c is a single total. Sum on write —
        // GET re-projects the sum into fullTimeEmployees with partTimeEmployees=null,
        // so the split is lossy on round-trip. Adding dedicated split columns is a
        // follow-up; see cap-schema-gap-resolution-plan.md.
        if (biz.fullTimeEmployees != null || biz.partTimeEmployees != null) {
            Integer ft = biz.fullTimeEmployees == null ? 0 : biz.fullTimeEmployees;
            Integer pt = biz.partTimeEmployees == null ? 0 : biz.partTimeEmployees;
            acct.VRNA__Number_of_Employees__c = ft + pt;
        }
        if (biz.yearsInBusiness != null && biz.yearsInBusiness >= 0) {
            // Caller supplies an integer year count; back-compute the start date so
            // existing consumers (Briza prefill, etc.) that read the date continue to
            // work. GET re-derives years from the date — round-trip is year-precision.
            acct.VRNA__Date_Business_Started__c = Date.today().addYears(-biz.yearsInBusiness);
        }
        // NAICS: caller supplies only `industryCode` (e.g. "541512"), so we can't
        // reuse RI_NaicsLookupHelper.getOrCreateNaicsCode (its 4-field WHERE
        // would never match an existing row when sicCode/industryTitle are blank).
        // Do a code-only lookup instead. If the org has a Business_NAICS_Code__c
        // row for that code, set the lookup and mirror Helper's text format.
        // Otherwise preserve the caller's input in Business_NAICS_Text__c so the
        // data isn't lost — the lookup stays null and a downstream NAICS lookup
        // workflow can resolve it later.
        if (String.isNotBlank(biz.industryCode)) {
            applyNaicsLookup(acct, biz);
        }
    }

    private static void applyNaicsLookup(Account acct, RI_CapDTO.BusinessDTO biz) {
        List<Business_NAICS_Code__c> matches;
        try {
            matches = [
                SELECT Id, NAICS_Code__c, NAICS_Description__c, Industry_Title__c
                FROM Business_NAICS_Code__c
                WHERE NAICS_Code__c = :biz.industryCode AND Is_Active__c = TRUE
                LIMIT 1
            ];
        } catch (Exception ignored) {
            // Org may not expose Business_NAICS_Code__c to this user. Fall through
            // to text-only preservation below.
            matches = new List<Business_NAICS_Code__c>();
        }
        if (!matches.isEmpty()) {
            Business_NAICS_Code__c naics = matches[0];
            acct.Business_NAICS_Code__c = naics.Id;
            String text = naics.NAICS_Code__c;
            if (String.isNotBlank(naics.NAICS_Description__c)) {
                text += ' - ' + naics.NAICS_Description__c;
            }
            if (String.isNotBlank(naics.Industry_Title__c)) {
                text += ' - ' + naics.Industry_Title__c;
            }
            acct.Business_NAICS_Text__c = text.left(255);
        } else {
            // No NAICS row for that code in this org — preserve caller input as
            // text so downstream automation can resolve it later.
            String text = biz.industryCode;
            if (String.isNotBlank(biz.industryDescription)) {
                text += ' - ' + biz.industryDescription;
            }
            acct.Business_NAICS_Text__c = text.left(255);
        }
    }

    private static String buildPersonName(String first, String middle, String last) {
        List<String> parts = new List<String>();
        if (String.isNotBlank(first)) {
            parts.add(first);
        }
        if (String.isNotBlank(middle)) {
            parts.add(middle);
        }
        if (String.isNotBlank(last)) {
            parts.add(last);
        }
        return String.join(parts, ' ');
    }

    // Transaction-scoped per-contact-insert outcomes from the last ingest() call.
    // Populated by upsertContacts so ingest() can include them in its response.
    @TestVisible
    private static List<Map<String, Object>> lastContactOutcomes;

    private static List<Contact> upsertContacts(
        RI_CapDTO dto,
        Id accountId,
        RI_CapDuplicateDetector.DuplicateSummary dupSummary
    ) {
        // Pin Contact RecordType explicitly so insert works for users that have
        // no profile-level default (e.g. the least-privilege CAP integration user).
        // Without this, insert errors with CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY
        // "record type missing for: Contact". Mirrors Account RT pinning in
        // applyAccountFields.
        Boolean isCommercial = dto.account != null && dto.account.type == 'commercial';
        String contactRtDev = isCommercial ? 'Business' : 'Individual';
        Id contactRtId = UTILS_RecordTypeCache.getRecordTypeId('Contact', contactRtDev);

        lastContactOutcomes = new List<Map<String, Object>>();
        if (dto.contacts == null || dto.contacts.isEmpty()) {
            return new List<Contact>();
        }

        // Dedupe by (accountId, email): collect incoming emails, look up matching
        // existing Contacts on this account, and route each input contact to either
        // an UPDATE (existing match) or INSERT (no match). Email match is case-
        // insensitive to align with Salesforce's case-insensitive email handling.
        Set<String> incomingEmailsLower = new Set<String>();
        for (RI_CapDTO.ContactDTO c : dto.contacts) {
            if (c != null && String.isNotBlank(c.email)) {
                incomingEmailsLower.add(c.email.toLowerCase());
            }
        }
        Map<String, Id> existingByEmailLower = new Map<String, Id>();
        if (!incomingEmailsLower.isEmpty()) {
            for (Contact existing : [
                SELECT Id, Email
                FROM Contact
                WHERE AccountId = :accountId AND Email != NULL
            ]) {
                if (existing.Email != null) {
                    existingByEmailLower.put(existing.Email.toLowerCase(), existing.Id);
                }
            }
        }

        // Build ordered list of all Contact SObjects (insert OR update); track which
        // are which so we can capture per-row outcomes in original DTO order.
        List<Contact> allOrdered = new List<Contact>();
        List<Boolean> isUpdate = new List<Boolean>();
        List<Contact> toInsert = new List<Contact>();
        List<Contact> toUpdate = new List<Contact>();
        for (Integer i = 0; i < dto.contacts.size(); i++) {
            RI_CapDTO.ContactDTO c = dto.contacts[i];
            Contact sf = new Contact();
            String emailLower = (c != null && c.email != null) ? c.email.toLowerCase() : null;
            Id matchedId = emailLower == null ? null : existingByEmailLower.get(emailLower);
            if (matchedId != null) {
                sf.Id = matchedId; // switch to update mode
            } else {
                sf.AccountId = accountId;
                if (contactRtId != null) {
                    sf.RecordTypeId = contactRtId;
                }
            }
            sf.FirstName = c.firstName;
            sf.LastName = c.lastName;
            sf.Email = c.email;
            sf.Phone = normalizePhone(c.phone);
            sf.MobilePhone = normalizePhone(c.mobilePhone);
            sf.Birthdate = parseDateSafe(c.dateOfBirth);
            sf.Is_Primary__c = c.isPrimary == true;
            sf.Contact_Role__c = c.role;
            sf.Occupation__c = c.occupation;
            if (c.consent != null) {
                sf.AllowTexting__c = c.consent.allowTexting == true;
                sf.Allow_Email__c = c.consent.allowEmail == true;
                sf.Allow_Voice__c = c.consent.allowVoice == true;
            }
            allOrdered.add(sf);
            isUpdate.add(matchedId != null);
            if (matchedId != null) {
                toUpdate.add(sf);
            } else {
                toInsert.add(sf);
            }
        }

        // Execute the two DMLs separately (partial-success). Build a lookup from
        // each SObject back to its SaveResult so the outcome loop can find both.
        Map<Contact, Database.SaveResult> resultBySObj = new Map<Contact, Database.SaveResult>();
        if (!toInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(toInsert, false);
            for (Integer j = 0; j < toInsert.size(); j++) {
                resultBySObj.put(toInsert[j], insertResults[j]);
            }
        }
        if (!toUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(toUpdate, false);
            for (Integer j = 0; j < toUpdate.size(); j++) {
                resultBySObj.put(toUpdate[j], updateResults[j]);
            }
        }

        // Emit per-row outcomes in the original DTO contact order.
        for (Integer i = 0; i < allOrdered.size(); i++) {
            Contact c = allOrdered[i];
            Database.SaveResult sr = resultBySObj.get(c);
            Map<String, Object> entry = new Map<String, Object>{
                'contactIndex' => i,
                'firstName' => c.FirstName,
                'lastName' => c.LastName,
                'email' => c.Email
            };
            if (sr != null && sr.isSuccess()) {
                entry.put('contactId', sr.getId());
                entry.put('status', isUpdate[i] ? 'updated_existing' : 'created');
                dupSummary.contacts.add(
                    new RI_CapDuplicateDetector.ObjectMatchOutcome(
                        sr.getId(),
                        isUpdate[i] ? 'reused' : 'created',
                        isUpdate[i] ? 'email_match' : 'new'
                    )
                );
            } else {
                entry.put('contactId', null);
                entry.put('status', 'failed');
                List<Map<String, Object>> errs = new List<Map<String, Object>>();
                if (sr != null) {
                    for (Database.Error err : sr.getErrors()) {
                        errs.add(
                            new Map<String, Object>{
                                'code' => String.valueOf(err.getStatusCode()),
                                'message' => err.getMessage(),
                                'fields' => err.getFields()
                            }
                        );
                        Logger.error(
                            'Contact ' +
                                i +
                                ' (' +
                                c.FirstName +
                                ' ' +
                                c.LastName +
                                ') ' +
                                (isUpdate[i] ? 'update' : 'insert') +
                                ' failed: ' +
                                err.getStatusCode() +
                                ' ' +
                                err.getMessage()
                        );
                    }
                }
                entry.put('errors', errs);
            }
            lastContactOutcomes.add(entry);
        }
        return allOrdered;
    }

    private static Submission__c insertEnvelope(
        RI_CapDTO dto,
        String rawPayload,
        String naturalKeyHash,
        Id accountId,
        Id underwritingId
    ) {
        Submission__c envelope = new Submission__c();
        envelope.Natural_Key_Hash__c = naturalKeyHash;
        envelope.Raw_Payload_JSON__c = truncate(rawPayload, 131072);
        envelope.Status__c = 'processing';
        envelope.Policy_Outcomes_JSON__c = '[]';
        envelope.Account__c = accountId;
        envelope.Underwriting__c = underwritingId;
        applySubmissionMetadata(envelope, dto.submission);
        Database.insert(envelope, true);
        // Tier-C catch-all: persist every wire-accepted scalar that has no
        // dedicated SObject column today as a (Field, Value) row on
        // RI_Submission_Attribute__c. Lossless capture for fields the
        // validator passes through but the ingest layer would otherwise drop.
        List<RI_Submission_Attribute__c> attrs = RI_CapTierCExtractor.extract(dto, envelope.Id);
        if (!attrs.isEmpty()) {
            Database.insert(attrs, false);
        }
        return envelope;
    }

    private static void applySubmissionMetadata(Submission__c envelope, RI_CapDTO.Submission meta) {
        if (meta == null) {
            return;
        }
        envelope.Source__c = meta.source;
        // Channel__c default of "API" is enforced at the field level — only write a non-blank override.
        if (String.isNotBlank(meta.channel)) {
            envelope.Channel__c = meta.channel;
        }
        envelope.Agent_Code__c = meta.agentCode;
        envelope.Remarks__c = meta.remarks;
        // Caller-supplied submission correlation id. Persisted so the
        // per-policy Queueables can stamp it onto every link row, and so
        // the GET projection / callback handler can echo it back to AH.
        if (String.isNotBlank(meta.xSubmissionId)) {
            envelope.External_Submission_Id__c = meta.xSubmissionId;
        }
        if (String.isNotBlank(meta.submittedAt)) {
            try {
                envelope.Submitted_At__c = (DateTime) JSON.deserialize('"' + meta.submittedAt + '"', DateTime.class);
            } catch (Exception ignored) {
                // leave null on parse failure; the validator should have caught format issues
            }
        }
        if (envelope.Submitted_At__c == null) {
            envelope.Submitted_At__c = System.now();
        }
    }

    private static List<Id> enqueuePolicyJobs(RI_CapDTO dto, Id accountId, Id envelopeId) {
        List<Id> jobIds = new List<Id>();
        Integer total = dto.policies.size();
        for (Integer i = 0; i < total; i++) {
            RI_CapPolicyDTO.PolicyDTO policy = dto.policies[i];
            Boolean isLast = (i == total - 1);
            // Pass envelopeId as the submissionId parameter so the queueable can
            // identify the parent Submission__c. The queueable signature still
            // accepts a String submissionId for backward compat; Phase 5 will
            // refactor it to take envelopeId directly.
            Id jobId = System.enqueueJob(
                new RI_CapPolicyQueueable(policy, i, total, accountId, envelopeId, envelopeId, isLast)
            );
            jobIds.add(jobId);
        }
        return jobIds;
    }

    private static List<Id> collectIds(List<Contact> contacts) {
        List<Id> ids = new List<Id>();
        for (Contact c : contacts) {
            if (c.Id != null) {
                ids.add(c.Id);
            }
        }
        return ids;
    }

    private static Date parseDateSafe(String iso) {
        if (String.isBlank(iso)) {
            return null;
        }
        try {
            return Date.valueOf(iso);
        } catch (Exception e) {
            return null;
        }
    }

    private static String truncate(String val, Integer maxLen) {
        if (val == null) {
            return null;
        }
        return val.length() > maxLen ? val.substring(0, maxLen) : val;
    }

    // Normalize caller-supplied phone numbers to the 10-digit form the org-wide
    // validation rules (e.g. Account.Check_for_Valid_Phone) expect. Accepts E.164
    // (+13035550199), formatted ((303) 555-0199), and bare 10-digit (3035550199).
    // Strips all non-digit chars, then drops a leading US country code (1) when
    // 11 digits remain. Returns null/blank inputs unchanged; returns the raw
    // digit string unchanged when the result is not 10 digits (the validation
    // rule will still reject it — surfaced through DML→400 mapping in ingest()).
    @TestVisible
    private static String normalizePhone(String raw) {
        if (String.isBlank(raw)) {
            return raw;
        }
        String digits = raw.replaceAll('[^0-9]', '');
        if (digits.length() == 11 && digits.startsWith('1')) {
            digits = digits.substring(1);
        }
        return digits;
    }

    // Canonicalize every phone slot on the envelope so downstream stages —
    // natural-key hash, dedupe lookup, Account/Contact insert — agree.
    @TestVisible
    private static void normalizeDtoPhones(RI_CapDTO dto) {
        if (dto == null) {
            return;
        }
        if (dto.account != null) {
            dto.account.phone = normalizePhone(dto.account.phone);
            dto.account.mobilePhone = normalizePhone(dto.account.mobilePhone);
        }
        if (dto.contacts != null) {
            for (RI_CapDTO.ContactDTO c : dto.contacts) {
                if (c == null) {
                    continue;
                }
                c.phone = normalizePhone(c.phone);
                c.mobilePhone = normalizePhone(c.mobilePhone);
            }
        }
    }
}
