/**
 * Data Transfer Objects for the Rating Master module.
 * Contains all wrapper classes used across controller, service, and API layers.
 */
public with sharing class RI_RatingMasterDTO {
    // ── Policy ──

    public class PolicyWrapper {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String lob; // Phoenix LOB code: HOME, AUTO, FLOOD
        @AuraEnabled
        public String policyType; // SF picklist: Homeowners, Personal Auto, etc.
        @AuraEnabled
        public String state; // ISO state code from the issuing-state picklist (can be stale/blank)
        @AuraEnabled
        public String riskState; // ISO state from the risk address — the property's actual location
        @AuraEnabled
        public String department; // Personal, Commercial
        @AuraEnabled
        public String accountId;
    }

    // ── Carrier Data (returned to LWC) ──

    public class CarrierDataWrapper {
        @AuraEnabled
        public List<CarrierRow> raterCarriers;
        @AuraEnabled
        public List<CarrierRow> exploreCarriers;
        // Populated only when the policy is Homeowners — Flood carriers (FLOOD LOB) for the
        // same state, so the LWC can render a paired Flood selection table.
        @AuraEnabled
        public List<CarrierRow> floodCarriers;
    }

    public class CarrierRow {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String carrierCode;
        @AuraEnabled
        public String carrierAccountId;
        @AuraEnabled
        public Decimal popularity;
        @AuraEnabled
        public String commission;
        @AuraEnabled
        public String commissionStatement;
        @AuraEnabled
        public Boolean isAppointed;
        @AuraEnabled
        public String appointmentStatus; // Appointed | In Progress | Request Now
        @AuraEnabled
        public Boolean setRequest;
        @AuraEnabled
        public Boolean hasCredential;
        @AuraEnabled
        public String portalUrl;
        @AuraEnabled
        public String logoUrl;
        @AuraEnabled
        public String rating;
        @AuraEnabled
        public String promotions;
    }

    // ── Phoenix API Response ──

    public class PhoenixCarrier {
        public String carrierCode;
        public String carrierName;
        public String carrierLogo;
        public String carrierWebsite;
        public List<PhoenixJurisdiction> jurisdictions;
    }

    public class PhoenixJurisdiction {
        public String stateOrProvinceName;
        public String stateOrProvinceCode;
        public String integrationType;
        public List<String> excludedPostalCodes;
    }

    // ── Policy Confirmation (pre-quoting modal) ──

    public class PolicyConfirmationData {
        @AuraEnabled
        public String policyId;
        @AuraEnabled
        public String effectiveDate;
        @AuraEnabled
        public String expirationDate;
        @AuraEnabled
        public String street;
        @AuraEnabled
        public String city;
        @AuraEnabled
        public String state;
        @AuraEnabled
        public String postalCode;
        @AuraEnabled
        public String county;
        @AuraEnabled
        public String lobWarning;
        // LOB enum name (HOME/FLOOD/AUTO) — lets the LWC branch to the home-specific UI.
        @AuraEnabled
        public String lobCode;
        // Existing Property__c records on the account. Only populated for HOME/FLOOD policies.
        @AuraEnabled
        public List<PropertyOption> properties;
    }

    public class PropertyOption {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String street;
        @AuraEnabled
        public String city;
        @AuraEnabled
        public String state;
        @AuraEnabled
        public String postalCode;
        @AuraEnabled
        public String county;
        // Non-blank when the record was enriched via Fenris (or another lookup source).
        // LWC uses this to decide whether to show the "Run property lookup" button.
        @AuraEnabled
        public String lookupSource;
    }

    // ── Multi-Policy Confirmation (pre-quoting accordion) ──

    public class MultiPolicyConfirmation {
        @AuraEnabled
        public String policyId;
        @AuraEnabled
        public String policyName;
        @AuraEnabled
        public String policyType;
        @AuraEnabled
        public String lobCode;
        @AuraEnabled
        public String effectiveDate;
        @AuraEnabled
        public String lobWarning;
        @AuraEnabled
        public List<AddressOption> addresses;
    }

    public class AddressOption {
        @AuraEnabled
        public String type; // 'RISK' | 'MAILING'
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String street;
        @AuraEnabled
        public String city;
        @AuraEnabled
        public String state;
        @AuraEnabled
        public String postalCode;
        @AuraEnabled
        public String country;
        @AuraEnabled
        public String county;
    }

    // ── Flood Bundle (Home submit side-effect) ──

    /**
     * Result of ensuring a Flood bundle for a Home quote submission.
     * floodQr is a fully-populated in-memory Quote_Request__c (Line_of_Business_Type__c='FLOOD'
     * and JSON_Payload__c already set) that the controller passes to RI_RMPrismService.submitQuote.
     * floodPayload is the same payload as a plain String for the @future persister.
     */
    public class FloodBundle {
        public Id floodPolicyId;
        public Id floodQuoteRequestId;
        public Quote_Request__c floodQr;
        public String floodPayload;
        public String carrierCodes;
        public Boolean quickQuote;
    }

    /**
     * Returned by the confirm-time `prepareFloodBundlesForPolicies` endpoint. The LWC keeps
     * this mapping in memory and hands the pre-computed `floodQuoteRequestId` to
     * `submitQuote` at submit time so the hot path can skip the find-or-create DML.
     */
    public class PreparedFloodBundle {
        @AuraEnabled
        public String pairedHomePolicyId;
        @AuraEnabled
        public String floodPolicyId;
        @AuraEnabled
        public String floodQuoteRequestId;
    }

    /**
     * Card data for the Quotes view's Flood section. One per Home that has a paired Flood QR.
     * The Quotes view skips submit on these (Flood was already submitted as a side-effect of
     * the Home's submit) and polls directly via checkQuoteStatus + getQuoteResults.
     */
    public class FloodCardWrapper {
        @AuraEnabled
        public String floodPolicyId;
        @AuraEnabled
        public String floodQuoteRequestId;
        @AuraEnabled
        public String pairedHomePolicyId;
        @AuraEnabled
        public String label;
        @AuraEnabled
        public Boolean hasTransaction;
    }

    // ── Quoting Session State ──

    public class QuotingSessionState {
        @AuraEnabled
        public Boolean hasExistingSession;
        @AuraEnabled
        public String quoteRequestId;
        @AuraEnabled
        public String lastStage; // 'Carrier Selection' or 'Q&A: SAGE_...'
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String carrierCodes;
        @AuraEnabled
        public Boolean isFullQuote;
        @AuraEnabled
        public List<QuestionHeaderWrapper> headers;
        @AuraEnabled
        public Integer resumeHeaderIndex; // which header to resume at (-1 = carrier selection)
        // User-selected Flood carrier codes stashed on the Home QR's payload so the
        // landing page can re-mark the Flood table on resume.
        @AuraEnabled
        public List<String> floodCarrierCodes;
    }

    // ── Quoting Start (returned to LWC) ──

    public class StartQuotingResult {
        @AuraEnabled
        public String quoteRequestId;
        @AuraEnabled
        public List<QuestionHeaderWrapper> headers;
    }

    public class QuestionHeaderWrapper {
        @AuraEnabled
        public String apiName;
        @AuraEnabled
        public String label;
        @AuraEnabled
        public Integer priority;
    }

    // ── Questions: now in RI_RMQuestionWrapper (standalone class) ──
    // ── Choices: now in RI_RMChoiceWrapper (standalone class) ──
    // ── Phoenix response parsing: now in RI_RMQuestionApiResponse (standalone class) ──

    // ── Carrier Credential Management (used by ri_credentialModal) ──

    public class CredentialContext {
        @AuraEnabled
        public CredentialLabel labels;
        @AuraEnabled
        public CredentialRecord existing; // null when no saved credential for this scope
    }

    public class CredentialLabel {
        @AuraEnabled
        public String usernameLabel;
        @AuraEnabled
        public String usernameTooltip;
        @AuraEnabled
        public String passwordLabel;
        @AuraEnabled
        public String passwordTooltip;
        @AuraEnabled
        public String subcodeLabel; // empty/null → LWC hides the subcode field
        @AuraEnabled
        public String subcodeTooltip;
    }

    public class CredentialRecord {
        @AuraEnabled
        public String recordId;
        @AuraEnabled
        public String username;
        @AuraEnabled
        public String password; // already decrypted server-side
        @AuraEnabled
        public String subcode;
    }

    // CredentialPayload was moved to top-level class RI_RMCredentialPayload — Apex's
    // @AuraEnabled parameter deserializer silently drops fields on inner-class DTOs.

    // ── LOB Mapping ──

    private static final Map<String, String> POLICY_TYPE_TO_LOB = new Map<String, String>{
        'Homeowners' => 'HOME',
        'Personal Auto' => 'AUTO',
        'Flood' => 'FLOOD',
        'Commercial General Liability' => 'CGL',
        'Workers Compensation' => 'WORK'
    };

    public static String toLobCode(String policyType) {
        return POLICY_TYPE_TO_LOB.containsKey(policyType) ? POLICY_TYPE_TO_LOB.get(policyType) : policyType;
    }
}