/**
 * @description Orchestrates the synchronous portion of a Submission API ingest:
 *              validates the payload, checks replay state on Submission__c,
 *              upserts Account + Contacts, creates/updates the envelope record,
 *              and enqueues one RI_SubmissionPolicyQueueable per policy.
 *
 *              Migrated from Quote_Request__c to the dedicated Submission__c
 *              SObject in Phase 1 (see ADR-011).
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.CognitiveComplexity')
public without sharing class RI_SubmissionIngestService {
    public static final String SOURCE_CREATION = 'Submission API';
    // VRNA__Policy__c.Creation_Source__c is a restricted picklist that does not yet include
    // a "Submission API" value, so reuse 'Wholesale' until the picklist is extended.
    public static final String POLICY_CREATION_SOURCE = 'Wholesale';
    private static final String API_VERSION = 'v2.0.0';

    // Transaction-scoped flag set by prepareExternalIds so upsertAccount can
    // tell whether the accountId was caller-supplied, natural-key-matched, or
    // server-generated. Reset at the top of every ingest() call.
    @TestVisible
    private static String accountIdMatchSource;

    /**
     * @description Ingests a submission.
     * @param dto The deserialized submission payload
     * @param rawPayload The original JSON body (staged on Submission__c.Raw_Payload_JSON__c for audit)
     * @return A result map with submissionId, accountId, contactIds, envelopeId, cached flag
     */
    public static Map<String, Object> ingest(RI_SubmissionDTO dto, String rawPayload) {
        accountIdMatchSource = null; // reset transaction-scoped flag
        RI_SubmissionApiValidator.validate(dto);

        String submissionId = resolveSubmissionId(dto);
        Submission__c existing = findEnvelopeBySubmissionId(submissionId);
        if (existing != null && existing.Ingest_Status__c == 'completed') {
            Logger.info('Submission replay detected for submissionId=' + submissionId + '; returning cached result');
            existing.Cached_Replay_At__c = System.now();
            Database.update(existing, false);
            return buildReplayResult(existing);
        }

        // Phase 5 (ADR-009): scan envelope for in-request duplicates by natural
        // key. Same-VIN vehicles, same-license drivers, same-email contacts all
        // fail-fast with DUPLICATE_IN_REQUEST. Runs before id generation so
        // structured errors point at user-supplied data.
        if (RI_SubmissionDuplicateDetector.isEnabled()) {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
        }

        // Phase 4: backfill any caller-omitted external ids so the rest of the
        // pipeline (queueables, dedupe summary, GET replay) sees a fully-populated
        // envelope. Done before any DML so a rollback leaves no orphaned ids.
        prepareExternalIds(dto);

        Savepoint sp = Database.setSavepoint();
        try {
            // Phase 5: synchronous duplicate summary captures account/contact outcomes.
            RI_SubmissionDuplicateDetector.DuplicateSummary dupSummary = new RI_SubmissionDuplicateDetector.DuplicateSummary();
            Account account = upsertAccount(dto, dupSummary);
            List<Contact> contacts = upsertContacts(dto, account.Id, dupSummary);
            Submission__c envelope = upsertEnvelope(
                dto,
                rawPayload,
                submissionId,
                existing,
                account.Id,
                contacts,
                dupSummary
            );
            List<Id> jobIds = enqueuePolicyJobs(dto, submissionId, account.Id, envelope.Id);

            Map<String, Object> result = new Map<String, Object>();
            result.put('submissionId', submissionId);
            result.put('accountId', account.Id);
            result.put('envelopeId', envelope.Id);
            result.put('contactIds', collectIds(contacts));
            result.put('policyJobIds', jobIds);
            result.put('ingestStatus', envelope.Ingest_Status__c);
            return result;
        } catch (RI_SubmissionValidationException ve) {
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
    private static void prepareExternalIds(RI_SubmissionDTO dto) {
        if (dto == null) {
            return;
        }
        if (dto.account != null) {
            Boolean wasBlank = String.isBlank(dto.account.accountId);
            // Phase 5 (ADR-009 D1): when accountId is blank, try natural-key
            // match (email + phone) BEFORE generating a fresh id. Matching after
            // generation would never reuse — the brand-new id would never collide.
            if (wasBlank && RI_SubmissionDuplicateDetector.isEnabled()) {
                Account match = RI_SubmissionDuplicateDetector.matchAccountByNaturalKey(dto.account);
                if (match != null && String.isNotBlank(match.Legacy_AccountId__c)) {
                    dto.account.accountId = match.Legacy_AccountId__c;
                    accountIdMatchSource = 'email_phone';
                }
            }
            if (String.isBlank(dto.account.accountId)) {
                dto.account.accountId = RI_SubmissionExternalIdGenerator.generate(
                    RI_SubmissionExternalIdGenerator.PREFIX_ACCOUNT
                );
                accountIdMatchSource = 'generated';
            } else if (accountIdMatchSource == null) {
                accountIdMatchSource = wasBlank ? 'generated' : 'accountId';
            }
        }
        if (dto.contacts != null) {
            for (RI_SubmissionDTO.ContactDTO c : dto.contacts) {
                if (c == null) {
                    continue;
                }
                c.contactId = RI_SubmissionExternalIdGenerator.resolve(
                    c.contactId,
                    RI_SubmissionExternalIdGenerator.PREFIX_CONTACT
                );
            }
        }
        if (dto.policies != null) {
            for (RI_SubmissionPolicyDTO.PolicyDTO p : dto.policies) {
                prepareExternalIdsForPolicy(p);
            }
        }
    }

    private static void prepareExternalIdsForPolicy(RI_SubmissionPolicyDTO.PolicyDTO p) {
        if (p == null) {
            return;
        }
        p.policyId = RI_SubmissionExternalIdGenerator.resolve(
            p.policyId,
            RI_SubmissionExternalIdGenerator.PREFIX_POLICY
        );
        if (p.drivers != null) {
            for (RI_SubmissionPolicyDTO.Driver d : p.drivers) {
                if (d == null) {
                    continue;
                }
                d.driverId = RI_SubmissionExternalIdGenerator.resolve(
                    d.driverId,
                    RI_SubmissionExternalIdGenerator.PREFIX_DRIVER
                );
            }
        }
        if (p.vehicles != null) {
            for (RI_SubmissionPolicyDTO.Vehicle v : p.vehicles) {
                if (v == null) {
                    continue;
                }
                v.vehicleId = RI_SubmissionExternalIdGenerator.resolve(
                    v.vehicleId,
                    RI_SubmissionExternalIdGenerator.PREFIX_VEHICLE
                );
            }
        }
        if (p.coverages != null) {
            for (RI_SubmissionPolicyDTO.Coverage c : p.coverages) {
                if (c == null) {
                    continue;
                }
                c.coverageId = RI_SubmissionExternalIdGenerator.resolve(
                    c.coverageId,
                    RI_SubmissionExternalIdGenerator.PREFIX_COVERAGE
                );
            }
        }
        if (p.locations != null) {
            for (RI_SubmissionPolicyDTO.Location l : p.locations) {
                if (l == null) {
                    continue;
                }
                l.locationId = RI_SubmissionExternalIdGenerator.resolve(
                    l.locationId,
                    RI_SubmissionExternalIdGenerator.PREFIX_LOCATION
                );
            }
        }
        if (p.beneficiaries != null) {
            for (RI_SubmissionPolicyDTO.Beneficiary b : p.beneficiaries) {
                if (b == null) {
                    continue;
                }
                b.beneficiaryId = RI_SubmissionExternalIdGenerator.resolve(
                    b.beneficiaryId,
                    RI_SubmissionExternalIdGenerator.PREFIX_BENEFICIARY
                );
            }
        }
    }

    private static String resolveSubmissionId(RI_SubmissionDTO dto) {
        if (dto.submission != null && String.isNotBlank(dto.submission.submissionId)) {
            return dto.submission.submissionId;
        }
        return RI_SubmissionExternalIdGenerator.generate(RI_SubmissionExternalIdGenerator.PREFIX_SUBMISSION);
    }

    @TestVisible
    private static String generateSubmissionId() {
        return RI_SubmissionExternalIdGenerator.generate(RI_SubmissionExternalIdGenerator.PREFIX_SUBMISSION);
    }

    private static Submission__c findEnvelopeBySubmissionId(String submissionId) {
        if (String.isBlank(submissionId)) {
            return null;
        }
        List<Submission__c> found = [
            SELECT Id, Submission_External_Id__c, Ingest_Status__c, Policy_Outcomes_JSON__c, Account__c
            FROM Submission__c
            WHERE Submission_External_Id__c = :submissionId
            LIMIT 1
        ];
        return found.isEmpty() ? null : found[0];
    }

    private static Map<String, Object> buildReplayResult(Submission__c envelope) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('submissionId', envelope.Submission_External_Id__c);
        result.put('envelopeId', envelope.Id);
        result.put('accountId', envelope.Account__c);
        result.put('ingestStatus', envelope.Ingest_Status__c);
        result.put('cached', true);
        if (String.isNotBlank(envelope.Policy_Outcomes_JSON__c)) {
            try {
                result.put('policies', JSON.deserializeUntyped(envelope.Policy_Outcomes_JSON__c));
            } catch (Exception ignored) {
                result.put('policies', envelope.Policy_Outcomes_JSON__c);
            }
        }
        return result;
    }

    private static Account upsertAccount(
        RI_SubmissionDTO dto,
        RI_SubmissionDuplicateDetector.DuplicateSummary dupSummary
    ) {
        RI_SubmissionDTO.AccountDTO a = dto.account;
        // accountIdMatchSource is set by prepareExternalIds and tells us whether
        // the id was caller-supplied, natural-key-matched, or server-generated.
        // Default to 'accountId' if anything is unset (defensive).
        String matchedBy = String.isBlank(accountIdMatchSource) ? 'accountId' : accountIdMatchSource;

        Account acct = new Account();
        acct.Legacy_AccountId__c = a.accountId;
        applyAccountFields(acct, a, dto.business);
        Schema.SObjectField extIdField = Account.Legacy_AccountId__c;
        Database.UpsertResult ur = Database.upsert(acct, extIdField, true);

        String outcome = ur.isCreated() ? 'created' : 'reused';
        dupSummary.account = new RI_SubmissionDuplicateDetector.ObjectMatchOutcome(a.accountId, outcome, matchedBy);
        return acct;
    }

    public static void applyAccountFields(
        Account acct,
        RI_SubmissionDTO.AccountDTO a,
        RI_SubmissionDTO.BusinessDTO biz
    ) {
        Boolean isCommercial = a.type == 'commercial';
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
        acct.Creation_Source__c = POLICY_CREATION_SOURCE;
        if (String.isNotBlank(a.agency)) {
            acct.Agency__c = a.agency;
        }
        if (String.isNotBlank(a.branch)) {
            acct.Branch__c = a.branch;
        }
        if (String.isNotBlank(a.referralSource)) {
            acct.VRNA__Referral_Source__c = a.referralSource;
        }
        if (String.isNotBlank(a.status)) {
            acct.Customer_Status__c = a.status;
        }
        applyAccountAddresses(acct, a);
        if (isCommercial && biz != null) {
            applyBusinessFields(acct, biz);
        }
    }

    private static void applyAccountAddresses(Account acct, RI_SubmissionDTO.AccountDTO a) {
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
        }
        RI_SubmissionDTO.Address billing = resolveBillingAddress(a);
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

    private static RI_SubmissionDTO.Address resolveBillingAddress(RI_SubmissionDTO.AccountDTO a) {
        if (a.billingAddress != null && a.billingAddress.sameAsMailing != true) {
            return a.billingAddress;
        }
        return a.mailingAddress;
    }

    private static void applyBusinessFields(Account acct, RI_SubmissionDTO.BusinessDTO biz) {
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
        RI_SubmissionDTO dto,
        Id accountId,
        RI_SubmissionDuplicateDetector.DuplicateSummary dupSummary
    ) {
        List<Contact> toUpsert = new List<Contact>();
        for (RI_SubmissionDTO.ContactDTO c : dto.contacts) {
            // Phase 4: generate contactId when blank
            c.contactId = RI_SubmissionExternalIdGenerator.resolve(
                c.contactId,
                RI_SubmissionExternalIdGenerator.PREFIX_CONTACT
            );
            Contact sf = new Contact();
            sf.AccountId = accountId;
            sf.Legacy_ContactId__c = c.contactId;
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
            toUpsert.add(sf);
        }
        if (toUpsert.isEmpty()) {
            return toUpsert;
        }
        // Split upsert: by Legacy_ContactId__c for those with one, plain insert for those without.
        List<Contact> withExt = new List<Contact>();
        List<Contact> noExt = new List<Contact>();
        for (Contact c : toUpsert) {
            if (String.isNotBlank(c.Legacy_ContactId__c)) {
                withExt.add(c);
            } else {
                noExt.add(c);
            }
        }
        if (!withExt.isEmpty()) {
            List<Database.UpsertResult> urs = Database.upsert(withExt, Contact.Legacy_ContactId__c, false);
            for (Integer i = 0; i < urs.size(); i++) {
                Database.UpsertResult ur = urs[i];
                if (ur.isSuccess()) {
                    dupSummary.contacts.add(
                        new RI_SubmissionDuplicateDetector.ObjectMatchOutcome(
                            withExt[i].Legacy_ContactId__c,
                            ur.isCreated() ? 'created' : 'reused',
                            'contactId'
                        )
                    );
                }
            }
        }
        if (!noExt.isEmpty()) {
            Database.insert(noExt, false);
            for (Contact c : noExt) {
                if (c.Id != null) {
                    dupSummary.contacts.add(
                        new RI_SubmissionDuplicateDetector.ObjectMatchOutcome(
                            c.Legacy_ContactId__c,
                            'created',
                            'generated'
                        )
                    );
                }
            }
        }
        return toUpsert;
    }

    private static Submission__c upsertEnvelope(
        RI_SubmissionDTO dto,
        String rawPayload,
        String submissionId,
        Submission__c existing,
        Id accountId,
        List<Contact> contacts,
        RI_SubmissionDuplicateDetector.DuplicateSummary dupSummary
    ) {
        Submission__c envelope = existing == null ? new Submission__c() : existing;
        envelope.Submission_External_Id__c = submissionId;
        envelope.Raw_Payload_JSON__c = truncate(rawPayload, 131072);
        envelope.Canonical_Envelope_JSON__c = truncate(JSON.serialize(dto, true), 131072);
        envelope.Ingest_Status__c = 'processing';
        envelope.Policy_Outcomes_JSON__c = '[]';
        envelope.Duplicate_Summary_JSON__c = dupSummary == null
            ? null
            : truncate(JSON.serialize(dupSummary, true), 32768);
        envelope.Account__c = accountId;
        envelope.Primary_Contact__c = findPrimaryContactId(dto, contacts);
        envelope.API_Version__c = API_VERSION;
        applySubmissionMetadata(envelope, dto.submission);
        if (envelope.Id == null) {
            Database.insert(envelope, true);
        } else {
            Database.update(envelope, true);
        }
        return envelope;
    }

    private static void applySubmissionMetadata(Submission__c envelope, RI_SubmissionDTO.Submission meta) {
        if (meta == null) {
            return;
        }
        envelope.Source__c = meta.source;
        envelope.Channel__c = meta.channel;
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

    private static Id findPrimaryContactId(RI_SubmissionDTO dto, List<Contact> contacts) {
        if (dto == null || dto.contacts == null || contacts == null) {
            return null;
        }
        for (Integer i = 0; i < dto.contacts.size() && i < contacts.size(); i++) {
            if (dto.contacts[i].isPrimary == true) {
                return contacts[i].Id;
            }
        }
        return null;
    }

    private static List<Id> enqueuePolicyJobs(RI_SubmissionDTO dto, String submissionId, Id accountId, Id envelopeId) {
        List<Id> jobIds = new List<Id>();
        Integer total = dto.policies.size();
        for (Integer i = 0; i < total; i++) {
            RI_SubmissionPolicyDTO.PolicyDTO policy = dto.policies[i];
            Boolean isLast = (i == total - 1);
            Id jobId = System.enqueueJob(
                new RI_SubmissionPolicyQueueable(policy, i, total, accountId, envelopeId, submissionId, isLast)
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
