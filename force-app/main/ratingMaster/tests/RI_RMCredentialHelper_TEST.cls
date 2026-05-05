@IsTest
private class RI_RMCredentialHelper_TEST {
    private static Carrier_Credential_Management__mdt mdt(
        Boolean isDefault, String states, String policyTypes, String userLabel
    ) {
        return new Carrier_Credential_Management__mdt(
            Is_Default__c = isDefault,
            Applicable_States__c = states,
            Applicable_Policy_Types__c = policyTypes,
            Username_Label__c = userLabel,
            Password_Label__c = 'Password',
            SubCode_Label__c = 'Sub'
        );
    }

    @IsTest
    static void pickLabelNulllistReturnsnull() {
        System.assertEquals(null, RI_RMCredentialHelper.pickLabel(null, RI_RMTestDataFactory.DEFAULT_STATE, RI_RMTestDataFactory.POLICY_TYPE_HOME));
        System.assertEquals(null, RI_RMCredentialHelper.pickLabel(new List<Carrier_Credential_Management__mdt>(), RI_RMTestDataFactory.DEFAULT_STATE, 'H'));
    }

    @IsTest
    static void pickLabelBlankstateorpolicytypeReturnsfallbackdefault() {
        Carrier_Credential_Management__mdt m = RI_RMCredentialHelper.pickLabel(
            new List<Carrier_Credential_Management__mdt>{ mdt(true, '', '', 'Default Label') },
            null,
            RI_RMTestDataFactory.POLICY_TYPE_HOME
        );
        System.assertEquals('Default Label', m.Username_Label__c);
    }

    @IsTest
    static void pickLabelFirstscopematchWins() {
        // pickLabel iterates in list order and returns the first row whose CSV
        // applicability matches both state and policyType. An empty CSV counts as
        // "applies to all", so a Default row with empty CSVs WILL match — meaning
        // list order determines the winner among matchers.
        List<Carrier_Credential_Management__mdt> rows = new List<Carrier_Credential_Management__mdt>{
            mdt(false, RI_RMTestDataFactory.DEFAULT_STATE, RI_RMTestDataFactory.POLICY_TYPE_HOME, 'Specific'),
            mdt(true, '', '', 'Default')
        };
        Carrier_Credential_Management__mdt picked = RI_RMCredentialHelper.pickLabel(
            rows, RI_RMTestDataFactory.DEFAULT_STATE, RI_RMTestDataFactory.POLICY_TYPE_HOME
        );
        System.assertEquals('Specific', picked.Username_Label__c);
    }

    @IsTest
    static void pickLabelNomatchFallsbacktodefault() {
        List<Carrier_Credential_Management__mdt> rows = new List<Carrier_Credential_Management__mdt>{
            mdt(true, '', '', 'Default'),
            mdt(false, 'TX', 'Auto', 'Specific')
        };
        Carrier_Credential_Management__mdt picked = RI_RMCredentialHelper.pickLabel(rows, RI_RMTestDataFactory.DEFAULT_STATE, RI_RMTestDataFactory.POLICY_TYPE_HOME);
        System.assertEquals('Default', picked.Username_Label__c);
    }

    @IsTest
    static void pickLabelNomatchNodefaultReturnsnull() {
        List<Carrier_Credential_Management__mdt> rows = new List<Carrier_Credential_Management__mdt>{
            mdt(false, 'TX', 'Auto', 'X')
        };
        System.assertEquals(null, RI_RMCredentialHelper.pickLabel(rows, RI_RMTestDataFactory.DEFAULT_STATE, RI_RMTestDataFactory.POLICY_TYPE_HOME));
    }

    @IsTest
    static void toLabelDtoNullmdtReturnsblank() {
        RI_RatingMasterDTO.CredentialLabel dto = RI_RMCredentialHelper.toLabelDto(null);
        System.assertEquals('', dto.usernameLabel);
        System.assertEquals('', dto.passwordLabel);
    }

    @IsTest
    static void toLabelDtoPopulatesfrommdt() {
        RI_RatingMasterDTO.CredentialLabel dto = RI_RMCredentialHelper.toLabelDto(mdt(true, '', '', 'U'));
        System.assertEquals('U', dto.usernameLabel);
        System.assertEquals('Password', dto.passwordLabel);
    }

    @IsTest
    static void validatePayloadThrowsonmissingfields() {
        try {
            RI_RMCredentialHelper.validatePayload(null);
            System.assert(false, 'expected throw');
        } catch (RI_RMCredentialHelper.CredentialValidationException e) {
            System.assert(e.getMessage().contains('required'));
        }
    }

    @IsTest
    static void validatePayloadEachfieldguard() {
        RI_RMCredentialPayload p = new RI_RMCredentialPayload();
        assertThrows(p, 'Carrier code');
        p.carrierCode = 'TRAV';
        assertThrows(p, 'State');
        p.state = RI_RMTestDataFactory.DEFAULT_STATE;
        assertThrows(p, 'Policy type');
        p.policyType = RI_RMTestDataFactory.POLICY_TYPE_HOME;
        assertThrows(p, 'Username');
        p.username = 'u';
        assertThrows(p, 'Password');
        p.password = 'pp';
        // Now passes
        RI_RMCredentialHelper.validatePayload(p);
    }

    private static void assertThrows(RI_RMCredentialPayload p, String expectMsgPart) {
        try {
            RI_RMCredentialHelper.validatePayload(p);
            System.assert(false, 'expected throw for ' + expectMsgPart);
        } catch (RI_RMCredentialHelper.CredentialValidationException e) {
            System.assert(e.getMessage().contains(expectMsgPart), 'msg=' + e.getMessage());
        }
    }
}
