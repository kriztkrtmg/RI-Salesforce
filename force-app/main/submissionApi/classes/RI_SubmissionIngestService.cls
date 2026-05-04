/**
 * @description Orchestrates the synchronous portion of a Submission API ingest:
 *              validates the payload, checks replay state on Quote_Request__c,
 *              upserts Account + Contacts, creates/updates the envelope record,
 *              and enqueues one RI_SubmissionPolicyQueueable per policy.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.CognitiveComplexity')
public without sharing class RI_SubmissionIngestService {
    public static final String SOURCE_CREATION = 'Submission API';
    // VRNA__Policy__c.Creation_Source__c is a restricted picklist that does not yet include
    // a "Submission API" value, so reuse 'Wholesale' until the picklist is extended.
    public static final String POLICY_CREATION_SOURCE = 'Wholesale';

    /**
     * @description Ingests a submission.
     * @param dto The deserialized submission payload
     * @param rawPayload The original JSON body (staged on Quote_Request__c.JSON_Payload__c for audit)
     * @return A result map with submissionId, accountId, contactIds, envelopeId, cached flag
     */
    public static Map<String, Object> ingest(RI_SubmissionDTO dto, String rawPayload) {
        RI_SubmissionApiValidator.validate(dto);

        String submissionId = resolveSubmissionId(dto);
        Quote_Request__c existing = findEnvelopeBySubmissionId(submissionId);
        if (existing != null && existing.Ingest_Status__c == 'completed') {
            Logger.info('Submission replay detected for submissionId=' + submissionId + '; returning cached result');
            return buildReplayResult(existing);
        }

        Savepoint sp = Database.setSavepoint();
        try {
            Account account = upsertAccount(dto);
            List<Contact> contacts = upsertContacts(dto, account.Id);
            Quote_Request__c envelope = upsertEnvelope(dto, rawPayload, submissionId, existing, account.Id);
            List<Id> jobIds = enqueuePolicyJobs(dto, submissionId, account.Id, envelope.Id);

            Map<String, Object> result = new Map<String, Object>();
            result.put('submissionId', submissionId);
            result.put('accountId', account.Id);
            result.put('envelopeId', envelope.Id);
            result.put('contactIds', collectIds(contacts));
            result.put('policyJobIds', jobIds);
            result.put('ingestStatus', envelope.Ingest_Status__c);
            return result;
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

    private static String resolveSubmissionId(RI_SubmissionDTO dto) {
        if (dto.submission != null && String.isNotBlank(dto.submission.submissionId)) {
            return dto.submission.submissionId;
        }
        return generateSubmissionId();
    }

    @TestVisible
    private static String generateSubmissionId() {
        Blob random = Crypto.generateAesKey(128);
        String hex = EncodingUtil.convertToHex(random);
        return 'sub-' +
            hex.substring(0, 8) +
            '-' +
            hex.substring(8, 12) +
            '-' +
            hex.substring(12, 16) +
            '-' +
            hex.substring(16, 20) +
            '-' +
            hex.substring(20, 32);
    }

    private static Quote_Request__c findEnvelopeBySubmissionId(String submissionId) {
        if (String.isBlank(submissionId)) {
            return null;
        }
        List<Quote_Request__c> found = [
            SELECT Id, Submission_Id__c, Ingest_Status__c, Ingest_Result_JSON__c, Callback_Url__c, Account__c
            FROM Quote_Request__c
            WHERE Submission_Id__c = :submissionId
            LIMIT 1
        ];
        return found.isEmpty() ? null : found[0];
    }

    private static Map<String, Object> buildReplayResult(Quote_Request__c envelope) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('submissionId', envelope.Submission_Id__c);
        result.put('envelopeId', envelope.Id);
        result.put('accountId', envelope.Account__c);
        result.put('ingestStatus', envelope.Ingest_Status__c);
        result.put('cached', true);
        if (String.isNotBlank(envelope.Ingest_Result_JSON__c)) {
            try {
                result.put('policies', JSON.deserializeUntyped(envelope.Ingest_Result_JSON__c));
            } catch (Exception ignored) {
                result.put('policies', envelope.Ingest_Result_JSON__c);
            }
        }
        return result;
    }

    private static Account upsertAccount(RI_SubmissionDTO dto) {
        RI_SubmissionDTO.AccountDTO a = dto.account;
        Account acct = new Account();
        acct.Legacy_AccountId__c = a.legacyAccountId;
        applyAccountFields(acct, a, dto.business);
        Schema.SObjectField extIdField = Account.Legacy_AccountId__c;
        Database.upsert(acct, extIdField, true);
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

    private static List<Contact> upsertContacts(RI_SubmissionDTO dto, Id accountId) {
        List<Contact> toUpsert = new List<Contact>();
        for (RI_SubmissionDTO.ContactDTO c : dto.contacts) {
            Contact sf = new Contact();
            sf.AccountId = accountId;
            sf.Legacy_ContactId__c = c.legacyContactId;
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
            Database.upsert(withExt, Contact.Legacy_ContactId__c, false);
        }
        if (!noExt.isEmpty()) {
            Database.insert(noExt, false);
        }
        return toUpsert;
    }

    private static Quote_Request__c upsertEnvelope(
        RI_SubmissionDTO dto,
        String rawPayload,
        String submissionId,
        Quote_Request__c existing,
        Id accountId
    ) {
        Quote_Request__c envelope = existing == null ? new Quote_Request__c() : existing;
        envelope.Submission_Id__c = submissionId;
        envelope.JSON_Payload__c = truncate(rawPayload, 131072);
        envelope.Ingest_Status__c = 'processing';
        envelope.Ingest_Result_JSON__c = '[]';
        envelope.Account__c = accountId;
        applyCallbackFields(envelope, dto.callback);
        if (envelope.Id == null) {
            Database.insert(envelope, true);
        } else {
            Database.update(envelope, true);
        }
        return envelope;
    }

    private static void applyCallbackFields(Quote_Request__c envelope, RI_SubmissionDTO.Callback cb) {
        if (cb == null) {
            envelope.Callback_Url__c = null;
            envelope.Callback_Headers_JSON__c = null;
            envelope.Callback_Secret__c = null;
            envelope.Callback_Status__c = null;
            return;
        }
        envelope.Callback_Url__c = cb.url;
        envelope.Callback_Headers_JSON__c = cb.headers == null ? null : JSON.serialize(cb.headers);
        envelope.Callback_Secret__c = cb.secret;
        envelope.Callback_Status__c = 'pending';
        envelope.Callback_Deliveries_JSON__c = '[]';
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
