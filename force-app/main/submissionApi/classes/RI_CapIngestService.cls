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

        // Compute the natural-key hash up-front. Same hash = same logical submission.
        String naturalKeyHash = RI_CapNaturalKeyHasher.hash(dto);

        // Idempotency: if a submission with this exact hash exists, return it
        // unmodified. Callers wanting to update should use PATCH /submissions/{id}.
        Submission__c existing = findEnvelopeByNaturalKey(naturalKeyHash);
        if (existing != null) {
            Logger.info(
                'Submission idempotent match for hash=' + naturalKeyHash + '; returning existing Id ' + existing.Id
            );
            return buildIdempotentResult(existing);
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
            String callbackUrl = (dto.submission == null) ? null : dto.submission.callbackUrl;
            RI_CapCallbackService.schedulePending(envelope.Id, callbackUrl);

            List<Id> jobIds = enqueuePolicyJobs(dto, account.Id, envelope.Id);

            Map<String, Object> result = new Map<String, Object>();
            result.put('submissionId', envelope.Id);
            result.put('accountId', account.Id);
            result.put('underwritingId', underwritingId);
            result.put('contactIds', collectIds(contacts));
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
        } catch (Exception e) {
            Database.rollback(sp);
            Logger.error('Submission ingest failure: ' + e.getMessage());
            throw new CalloutException('Submission ingest failed: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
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
            // No `Legacy_*Id__c` is written for new records — Salesforce Id is the
            // sole identifier in the public contract. Replay safety lives on the
            // Submission__c envelope (submissionId); record matching for replay
            // uses natural-key dedupe (email + phone + name) on Account.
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

    private static Map<String, Object> buildIdempotentResult(Submission__c envelope) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('submissionId', envelope.Id);
        result.put('accountId', envelope.Account__c);
        result.put('underwritingId', envelope.Underwriting__c);
        result.put('status', envelope.Status__c);
        result.put('idempotent', true);
        if (String.isNotBlank(envelope.Policy_Outcomes_JSON__c)) {
            try {
                result.put('policies', JSON.deserializeUntyped(envelope.Policy_Outcomes_JSON__c));
            } catch (Exception ignored) {
                result.put('policies', envelope.Policy_Outcomes_JSON__c);
            }
        }
        return result;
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
        acct.Phone = a.phone;
        if (String.isNotBlank(a.mobilePhone)) {
            acct.VRNA__Cell_Phone__c = a.mobilePhone;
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
        if (a.mailingAddress != null) {
            acct.ShippingStreet = a.mailingAddress.street;
            acct.ShippingCity = a.mailingAddress.city;
            acct.ShippingPostalCode = a.mailingAddress.postalCode;
            // Org uses State/Country picklists (DCL); populate both code and name fields
            // so the platform can resolve the entry. Invalid codes land on the *Code field
            // and the platform retains them verbatim.
            if (String.isNotBlank(a.mailingAddress.state)) {
                acct.ShippingStateCode = a.mailingAddress.state;
            }
            if (String.isNotBlank(a.mailingAddress.country)) {
                acct.ShippingCountryCode = a.mailingAddress.country;
            }
            // Optional county — only persisted for the mailing address (no
            // dedicated billing-county field on Account).
            if (String.isNotBlank(a.mailingAddress.county)) {
                acct.Mailing_County__c = a.mailingAddress.county;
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
        return a.mailingAddress;
    }

    private static void applyBusinessFields(Account acct, RI_CapDTO.BusinessDTO biz) {
        acct.VRNA__D_B_A__c = biz.dba;
        acct.VRNA__Federal_TaxID__c = biz.fein;
        if (String.isNotBlank(biz.entityType)) {
            acct.VRNA__Organization_Type__c = biz.entityType;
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

    private static List<Contact> upsertContacts(
        RI_CapDTO dto,
        Id accountId,
        RI_CapDuplicateDetector.DuplicateSummary dupSummary
    ) {
        // Server owns identity — every contact gets a fresh Salesforce Id via plain insert.
        // Caller-supplied contactId is already blanked by prepareExternalIds.
        List<Contact> toInsert = new List<Contact>();
        for (RI_CapDTO.ContactDTO c : dto.contacts) {
            Contact sf = new Contact();
            sf.AccountId = accountId;
            sf.FirstName = c.firstName;
            sf.LastName = c.lastName;
            sf.Email = c.email;
            sf.Phone = c.phone;
            sf.MobilePhone = c.mobilePhone;
            sf.Birthdate = parseDateSafe(c.dateOfBirth);
            sf.Is_Primary__c = c.isPrimary == true;
            sf.Contact_Role__c = c.role;
            sf.Occupation__c = c.occupation;
            if (c.consent != null) {
                sf.AllowTexting__c = c.consent.allowTexting == true;
                sf.Allow_Email__c = c.consent.allowEmail == true;
                sf.Allow_Voice__c = c.consent.allowVoice == true;
            }
            toInsert.add(sf);
        }
        if (toInsert.isEmpty()) {
            return toInsert;
        }
        Database.insert(toInsert, false);
        for (Contact c : toInsert) {
            if (c.Id != null) {
                dupSummary.contacts.add(new RI_CapDuplicateDetector.ObjectMatchOutcome(c.Id, 'created', 'new'));
            }
        }
        return toInsert;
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
}
