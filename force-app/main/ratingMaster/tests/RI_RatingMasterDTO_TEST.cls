@IsTest
private class RI_RatingMasterDTO_TEST {
    @IsTest
    static void allInnerWrappersConstructandserialize() {
        RI_RatingMasterDTO.PolicyWrapper p = new RI_RatingMasterDTO.PolicyWrapper();
        p.id = 'a';
        p.name = 'Test';
        p.lob = RI_RMTestDataFactory.LOB_HOME;
        p.policyType = RI_RMTestDataFactory.POLICY_TYPE_HOME;
        p.state = RI_RMTestDataFactory.DEFAULT_STATE;
        p.accountId = 'b';

        RI_RatingMasterDTO.CarrierRow row = new RI_RatingMasterDTO.CarrierRow();
        row.id = 'c';
        row.name = 'Travelers';
        row.carrierCode = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
        row.commission = '12';
        row.popularity = 2;
        row.hasCredential = true;
        row.isAppointed = true;
        row.setRequest = false;
        row.appointmentStatus = 'Appointed';

        RI_RatingMasterDTO.PhoenixCarrier ph = new RI_RatingMasterDTO.PhoenixCarrier();
        ph.carrierCode = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
        ph.carrierName = 'Travelers';
        ph.carrierLogo = 'logo';
        ph.carrierWebsite = 'site';

        RI_RatingMasterDTO.PhoenixJurisdiction pj = new RI_RatingMasterDTO.PhoenixJurisdiction();
        pj.stateOrProvinceCode = RI_RMTestDataFactory.DEFAULT_STATE;
        pj.integrationType = 'EZLYNX';
        ph.jurisdictions = new List<RI_RatingMasterDTO.PhoenixJurisdiction>{ pj };

        RI_RatingMasterDTO.CarrierDataWrapper data = new RI_RatingMasterDTO.CarrierDataWrapper();
        data.raterCarriers = new List<RI_RatingMasterDTO.CarrierRow>{ row };
        data.exploreCarriers = new List<RI_RatingMasterDTO.CarrierRow>();
        data.floodCarriers = new List<RI_RatingMasterDTO.CarrierRow>();

        RI_RatingMasterDTO.QuotingSessionState s = new RI_RatingMasterDTO.QuotingSessionState();
        s.hasExistingSession = true;
        s.quoteRequestId = 'q';
        s.carrierCodes = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
        s.isFullQuote = false;

        RI_RatingMasterDTO.PolicyConfirmationData cd = new RI_RatingMasterDTO.PolicyConfirmationData();
        cd.policyId = 'a';
        cd.state = RI_RMTestDataFactory.DEFAULT_STATE;

        RI_RatingMasterDTO.MultiPolicyConfirmation m = new RI_RatingMasterDTO.MultiPolicyConfirmation();
        m.policyId = 'a';
        m.policyType = RI_RMTestDataFactory.POLICY_TYPE_HOME;
        m.addresses = new List<RI_RatingMasterDTO.AddressOption>();

        RI_RatingMasterDTO.PreparedFloodBundle bndl = new RI_RatingMasterDTO.PreparedFloodBundle();
        bndl.pairedHomePolicyId = 'h';
        bndl.floodPolicyId = 'f';
        bndl.floodQuoteRequestId = 'q';

        RI_RatingMasterDTO.QuestionHeaderWrapper hdr = new RI_RatingMasterDTO.QuestionHeaderWrapper();
        hdr.label = 'Property';
        hdr.apiName = RI_QuestionCategoryType.SAGE_PARTY_HOME.name();
        hdr.priority = 1;

        RI_RatingMasterDTO.StartQuotingResult sr = new RI_RatingMasterDTO.StartQuotingResult();
        sr.quoteRequestId = 'q';
        sr.headers = new List<RI_RatingMasterDTO.QuestionHeaderWrapper>{ hdr };

        RI_RatingMasterDTO.FloodCardWrapper fc = new RI_RatingMasterDTO.FloodCardWrapper();
        fc.floodPolicyId = 'f';
        fc.floodQuoteRequestId = 'q';
        fc.pairedHomePolicyId = 'h';
        fc.label = 'Flood';
        fc.hasTransaction = false;

        RI_RatingMasterDTO.CredentialContext ctx = new RI_RatingMasterDTO.CredentialContext();
        RI_RatingMasterDTO.CredentialLabel lbl = new RI_RatingMasterDTO.CredentialLabel();
        lbl.usernameLabel = 'Username';
        lbl.passwordLabel = 'Password';
        ctx.labels = lbl;

        RI_RatingMasterDTO.CredentialRecord rec = new RI_RatingMasterDTO.CredentialRecord();
        rec.recordId = 'a';
        rec.username = 'u';
        rec.password = 'p';
        rec.subcode = '12';
        ctx.existing = rec;

        // Serialization sanity check across all wrappers
        System.assertNotEquals(null, JSON.serialize(p));
        System.assertNotEquals(null, JSON.serialize(data));
        System.assertNotEquals(null, JSON.serialize(ph));
        System.assertNotEquals(null, JSON.serialize(s));
        System.assertNotEquals(null, JSON.serialize(cd));
        System.assertNotEquals(null, JSON.serialize(m));
        System.assertNotEquals(null, JSON.serialize(bndl));
        System.assertNotEquals(null, JSON.serialize(sr));
        System.assertNotEquals(null, JSON.serialize(fc));
        System.assertNotEquals(null, JSON.serialize(ctx));
    }
}
