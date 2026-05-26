/**
 * Thin wrapper over RI_TestUtility for the ratingMaster test suite.
 *
 * Delegates record creation to the shared org factory wherever possible and
 * only adds rating-master-specific overrides (LOB-specific policy types, the
 * Quote_Request__c shape ratingMaster expects, JSON fixtures, Auth0 cache
 * seeding). Field defaults — addresses, names, emails, phones, record-type
 * ids — all come from RI_TestUtility so any future schema change ripples
 * through both suites in lockstep.
 */
@IsTest
@SuppressWarnings('PMD.AvoidGlobalModifier')
public class RI_RMTestDataFactory {
    public static final String DEFAULT_STATE = 'GA';
    public static final String LOB_HOME = RI_LineOfBusinessType.HOME.name();
    public static final String LOB_AUTO = RI_LineOfBusinessType.AUTO.name();
    public static final String LOB_FLOOD = RI_LineOfBusinessType.FLOOD.name();
    public static final String POLICY_TYPE_HOME = 'Homeowners';
    public static final String POLICY_TYPE_AUTO = 'Personal Auto';
    public static final String POLICY_TYPE_FLOOD = 'Flood';
    public static final String CARRIER_CODE_TRAVELERS = 'TRAVELERS';
    public static final String CARRIER_CODE_NEPTUNE = 'NEPTUNE';
    public static final String AUTH0_KEY_PHOENIX = 'Phoenix';
    public static final String AUTH0_KEY_PRISM = 'Prism_Next';

    /* ========== Accounts ========== */

    public static Account newIndividualAccount(String name) {
        Account a = RI_TestUtility.createAccount(name);
        insert a;
        return a;
    }

    public static Account newIndividualAccount() {
        return newIndividualAccount('RM Test Account');
    }

    public static Account newCarrierAccount(String name) {
        Account a = RI_TestUtility.createCarrierAccount(name);
        insert a;
        return a;
    }

    public static Account newCarrierAccount() {
        return newCarrierAccount('RM Carrier');
    }

    /* ========== Policies ========== */

    /** RI_TestUtility.createPolicy defaults to Homeowners — perfect for Home tests. */
    public static VRNA__Policy__c newHomePolicy(Id accountId) {
        VRNA__Policy__c p = RI_TestUtility.createPolicy(accountId, 'Quoting', false);
        // Required for getCarrierDataForPolicy → queryRaterCarriers LIKE %department% filter.
        // Defaults to null otherwise, which makes the SOQL match '%null%' and return nothing.
        p.VRNA__Department__c = 'Personal';
        insert p;
        return p;
    }

    public static VRNA__Policy__c newAutoPolicy(Id accountId) {
        VRNA__Policy__c p = RI_TestUtility.createPolicy(accountId, 'Quoting', false);
        p.VRNA__Policy_Type__c = POLICY_TYPE_AUTO;
        insert p;
        return p;
    }

    public static VRNA__Policy__c newFloodPolicy(Id accountId) {
        VRNA__Policy__c p = RI_TestUtility.createPolicy(accountId, 'Quoting', false);
        p.VRNA__Policy_Type__c = POLICY_TYPE_FLOOD;
        insert p;
        return p;
    }

    /** Generic helper for tests that need to drive the policy type explicitly. */
    public static VRNA__Policy__c newPolicy(Id accountId, String policyType) {
        VRNA__Policy__c p = RI_TestUtility.createPolicy(accountId, 'Quoting', false);
        if (String.isNotBlank(policyType)) {
            p.VRNA__Policy_Type__c = policyType;
        }
        insert p;
        return p;
    }

    /* ========== Quote_Request__c ========== */

    /**
     * RI_TestUtility.createQuoteRequest is AUTO-flavoured and lacks Policy__c — we
     * override LOB / state / policy here so ratingMaster code paths see exactly the
     * inputs they need (Quoting_State__c, Carrier_Codes__c, Status__c).
     */
    public static Quote_Request__c newQuoteRequest(Id policyId, String lob, String state) {
        Quote_Request__c qr = RI_TestUtility.createQuoteRequest();
        qr.Policy__c = policyId;
        qr.Line_of_Business_Type__c = lob;
        qr.Quoting_State__c = state;
        qr.Status__c = 'Beginning Quoting';
        qr.Source__c = 'QuickCreate';
        qr.Quick_Quote__c = true;
        qr.Carrier_Codes__c = CARRIER_CODE_TRAVELERS;
        qr.Transaction_Id__c = null;
        insert qr;
        return qr;
    }

    public static Quote_Request__c newHomeQuoteRequest(Id policyId) {
        return newQuoteRequest(policyId, LOB_HOME, DEFAULT_STATE);
    }

    public static Quote_Request__c newQuoteRequestWithPayload(
        Id policyId,
        String lob,
        String state,
        String jsonPayload
    ) {
        Quote_Request__c qr = newQuoteRequest(policyId, lob, state);
        qr.JSON_Payload__c = jsonPayload;
        update qr;
        return qr;
    }

    /* ========== Carrier_Attribute__c ========== */

    public static Carrier_Attribute__c newCarrierAttribute(
        Id carrierAccountId,
        String code,
        String state,
        String lobAppointed
    ) {
        // Carrier_Attribute__c.Quoting_Portal_URL__c is a formula off Carrier__r.Carrier_Portal_URL__c —
        // populate the Account so the formula resolves for resolvePortalUrl().
        Account carrierAcc = [SELECT Id, Carrier_Portal_URL__c FROM Account WHERE Id = :carrierAccountId];
        if (String.isBlank(carrierAcc.Carrier_Portal_URL__c)) {
            carrierAcc.Carrier_Portal_URL__c = 'https://test.example.com/portal/' + code;
            update carrierAcc;
        }
        Carrier_Attribute__c ca = RI_TestUtility.createCarrierAttribute(
            carrierAccountId, code, lobAppointed, state
        );
        // Rating__c is null by default; the rater SOQL filter `Rating__c != 'Not Accepting'`
        // returns false for null values, so the row is excluded. Set Accepting so the
        // query returns it and buildCarrierRows runs.
        ca.Rating__c = 'Accepting';
        insert ca;
        return ca;
    }

    public static Carrier_Attribute__c seedCarrierAttributeForCredential(
        String carrierCode,
        String state,
        String policyType
    ) {
        Account carrier = newCarrierAccount('Carrier ' + carrierCode);
        return newCarrierAttribute(carrier.Id, carrierCode, state, policyType);
    }

    /* ========== Agent_Carrier_Credential__c ========== */

    public static Agent_Carrier_Credential__c newAgentCredential(
        Id agentId,
        String carrierCode,
        String state,
        String policyType
    ) {
        Agent_Carrier_Credential__c c = RI_TestUtility.createAgentCarrierCredential(
            agentId, carrierCode, 'Carrier ' + carrierCode, state, policyType, '12345'
        );
        c.SubCode_Label__c = 'Agent ID';
        insert c;
        return c;
    }

    /* ========== Proposed_Carrier__c ========== */

    public static Proposed_Carrier__c newProposedCarrier(Id policyId, Id carrierAccountId) {
        Proposed_Carrier__c pc = RI_TestUtility.createProposedCarrier(carrierAccountId, policyId);
        pc.Source__c = 'Quoting Tool';
        pc.Policy_Term__c = '12';
        insert pc;
        return pc;
    }

    /* ========== Renegade_Org_Settings__c ========== */

    public static Renegade_Org_Settings__c upsertOrgSettings() {
        Renegade_Org_Settings__c s = Renegade_Org_Settings__c.getOrgDefaults();
        if (s == null || s.Id == null) {
            s = new Renegade_Org_Settings__c(
                SetupOwnerId = UserInfo.getOrganizationId(),
                Renegade_Base_URL__c = 'https://test.example.com'
            );
            insert s;
        } else if (String.isBlank(s.Renegade_Base_URL__c)) {
            s.Renegade_Base_URL__c = 'https://test.example.com';
            update s;
        }
        return s;
    }

    /**
     * Adds AES256 key + IV to the org settings so RI_QuotingCredsHelper.encrypt /
     * decrypt round-trips work in test transactions. Test changes roll back, so
     * production keys are unaffected.
     */
    public static Renegade_Org_Settings__c upsertOrgSettingsWithEnigmaKeys() {
        Renegade_Org_Settings__c s = upsertOrgSettings();
        if (String.isBlank(s.Enigma_Key__c) || String.isBlank(s.Enigma_IV__c)) {
            s.Enigma_Key__c = EncodingUtil.base64Encode(Crypto.generateAesKey(256));
            s.Enigma_IV__c = EncodingUtil.base64Encode(Crypto.generateAesKey(128));
            upsert s;
        }
        return s;
    }

    /* ========== Question wrapper helpers ========== */

    public static RI_RMQuestionWrapper newQuestionWrapper(String questionId, String inputType, String category) {
        RI_RMQuestionWrapper q = new RI_RMQuestionWrapper();
        q.questionId = questionId;
        q.inputType = inputType;
        q.category = category;
        q.acordPath = 'policyData.' + questionId;
        q.label = questionId + ' label';
        q.questionDisplayOrder = 1;
        return q;
    }

    /* ========== JSON payload helpers ========== */

    public static String phoenixQuestionsJson() {
        // Mirrors the Phoenix questions response shape consumed by RI_RMQuestionApiResponse:
        //   QuestionObject = { id, acordPath, presentation:{label,inputType,priority,category,...},
        //                      choiceDetail:{choices,dependentQuestionIds} }
        return '[{"id":"Q1","acordPath":"policyData.Q1",' +
            '"presentation":{"label":"Q1","inputType":"TEXT","priority":1,"mandatory":true,' +
            '"category":"' + RI_QuestionCategoryType.SAGE_PARTY_HOME.name() + '"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}]';
    }

    public static String phoenixCarriersJson() {
        return '[{"carrierCode":"' + CARRIER_CODE_TRAVELERS + '","carrierName":"Travelers","carrierLogo":"logo",' +
            '"jurisdictions":[{"stateOrProvinceCode":"' + DEFAULT_STATE + '","integrationType":"EZLYNX"}]}]';
    }

    public static String prismSuccessJson(String transactionId) {
        return '{"status":200,"data":{"transaction_id":"' + transactionId + '"}}';
    }

    public static String prismResultJson() {
        return '{"status":200,"data":{"transactionId":"tx-1","carrierData":[{"carrierCode":"' +
            CARRIER_CODE_TRAVELERS + '","carrierName":"Travelers","status":"SUCCEEDED"}]}}';
    }

    public static String auth0TokenJson() {
        return '{"access_token":"fake-token","expires_in":3600,"token_type":"Bearer"}';
    }

    /* ========== Auth0 token mocking ========== */

    /**
     * Registers a fake Auth0 access token with RI_Auth0TokenService. When this is set
     * and Test.isRunningTest() is true, the service returns the fake token directly,
     * bypassing the Cache.Org read, Service_API_Setting__mdt lookup, and Auth0 mint
     * callout. Same runtime-mock pattern as RI_BrizaHelper.getBrizaCarrierMappers.
     */
    public static void seedAuth0Token(String serviceKey, String token) {
        RI_Auth0TokenService.setMockToken(serviceKey, token);
    }

    public static void seedDefaultAuth0Tokens() {
        seedAuth0Token(AUTH0_KEY_PHOENIX, 'fake-phoenix-token');
        seedAuth0Token(AUTH0_KEY_PRISM, 'fake-prism-token');
    }
}
