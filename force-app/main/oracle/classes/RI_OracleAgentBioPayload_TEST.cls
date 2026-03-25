/**
 * @description Unit tests for RI_OracleAgentBioPayload.
 * @author Niroj Poudel
 */
@isTest
private class RI_OracleAgentBioPayload_TEST {
    // ─── Constructor ────────────────────────────────────────────────────────────

    @isTest
    static void constructor_setsDefaults() {
        Test.startTest();
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Test.stopTest();

        System.assertEquals('12345', payload.npn, 'NPN should match');
        System.assertEquals(
            RI_OracleAgentBioPayload.ToneType.professional,
            payload.tone,
            'Default tone should be professional'
        );
        System.assertEquals('medium', payload.length, 'Default length should be medium');
        System.assertEquals(
            RI_OracleAgentBioPayload.FormatType.paragraph,
            payload.format,
            'Default format should be paragraph'
        );
        System.assertEquals(false, payload.regenerate, 'Default regenerate should be false');
        System.assertEquals(
            RI_OracleAgentBioPayload.FocusAreaType.values().size(),
            payload.focusAreas.size(),
            'Default focusAreas should contain all values'
        );
    }

    // ─── setTone ────────────────────────────────────────────────────────────────

    @isTest
    static void setTone_validValue_setsTone() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setTone('trustworthy');
        Test.stopTest();

        System.assertEquals(RI_OracleAgentBioPayload.ToneType.trustworthy, payload.tone, 'Tone should be trustworthy');
    }

    @isTest
    static void setTone_caseInsensitive_setsTone() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setTone('CONCISE');
        Test.stopTest();

        System.assertEquals(RI_OracleAgentBioPayload.ToneType.concise, payload.tone, 'Tone should be concise');
    }

    @isTest
    static void setTone_blank_noOp() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setTone('  ');
        Test.stopTest();

        System.assertEquals(RI_OracleAgentBioPayload.ToneType.professional, payload.tone, 'Tone should remain default');
    }

    @isTest
    static void setTone_invalid_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        try {
            payload.setTone('aggressive');
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assert(e.getMessage().contains('aggressive'), 'Exception message should contain invalid value');
        }
        Test.stopTest();
    }

    // ─── setLength ──────────────────────────────────────────────────────────────

    @isTest
    static void setLength_short_setsShort() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setLength('short');
        Test.stopTest();

        System.assertEquals('short', payload.length, 'Length should be short');
    }

    @isTest
    static void setLength_long_setsLong() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setLength('long');
        Test.stopTest();

        System.assertEquals('long', payload.length, 'Length should be long');
    }

    @isTest
    static void setLength_medium_setsMedium() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        payload.setLength('short');

        Test.startTest();
        payload.setLength('medium');
        Test.stopTest();

        System.assertEquals('medium', payload.length, 'Length should be medium');
    }

    @isTest
    static void setLength_caseInsensitive_setsLength() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setLength('SHORT');
        Test.stopTest();

        System.assertEquals('short', payload.length, 'Length should be short');
    }

    @isTest
    static void setLength_blank_noOp() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setLength('');
        Test.stopTest();

        System.assertEquals('medium', payload.length, 'Length should remain default');
    }

    @isTest
    static void setLength_invalid_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        try {
            payload.setLength('tiny');
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assert(e.getMessage().contains('tiny'), 'Exception message should contain invalid value');
        }
        Test.stopTest();
    }

    // ─── setFormat ──────────────────────────────────────────────────────────────

    @isTest
    static void setFormat_validValue_setsFormat() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setFormat('bullet');
        Test.stopTest();

        System.assertEquals(RI_OracleAgentBioPayload.FormatType.bullet, payload.format, 'Format should be bullet');
    }

    @isTest
    static void setFormat_blank_noOp() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setFormat(null);
        Test.stopTest();

        System.assertEquals(
            RI_OracleAgentBioPayload.FormatType.paragraph,
            payload.format,
            'Format should remain default'
        );
    }

    @isTest
    static void setFormat_invalid_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        try {
            payload.setFormat('table');
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assert(e.getMessage().contains('table'), 'Exception message should contain invalid value');
        }
        Test.stopTest();
    }

    // ─── setFocusAreas ──────────────────────────────────────────────────────────

    @isTest
    static void setFocusAreas_validList_setsFocusAreas() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        payload.setFocusAreas(new List<String>{ 'experience', 'states' });
        Test.stopTest();

        System.assertEquals(2, payload.focusAreas.size(), 'Should have 2 focus areas');
        System.assertEquals(
            RI_OracleAgentBioPayload.FocusAreaType.experience,
            payload.focusAreas[0],
            'First focus area should be experience'
        );
        System.assertEquals(
            RI_OracleAgentBioPayload.FocusAreaType.states,
            payload.focusAreas[1],
            'Second focus area should be states'
        );
    }

    @isTest
    static void setFocusAreas_null_noOp() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Integer originalSize = payload.focusAreas.size();

        Test.startTest();
        payload.setFocusAreas(null);
        Test.stopTest();

        System.assertEquals(originalSize, payload.focusAreas.size(), 'Focus areas should remain unchanged');
    }

    @isTest
    static void setFocusAreas_empty_noOp() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Integer originalSize = payload.focusAreas.size();

        Test.startTest();
        payload.setFocusAreas(new List<String>());
        Test.stopTest();

        System.assertEquals(originalSize, payload.focusAreas.size(), 'Focus areas should remain unchanged');
    }

    @isTest
    static void setFocusAreas_invalid_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');

        Test.startTest();
        try {
            payload.setFocusAreas(new List<String>{ 'experience', 'unknown' });
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assert(e.getMessage().contains('unknown'), 'Exception message should contain invalid value');
        }
        Test.stopTest();
    }
}
