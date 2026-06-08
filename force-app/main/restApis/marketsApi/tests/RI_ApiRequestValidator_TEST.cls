/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-26-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_ApiRequestValidator_TEST {
    @IsTest
    static void requireParam_blank_throws() {
        try {
            RI_ApiRequestValidator.requireParam('', 'foo');
            System.assert(false, 'Expected ValidationException');
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
            System.assert(ve.getMessage().contains('foo'));
        }
    }

    @IsTest
    static void validateSource_validValues_pass() {
        RI_ApiRequestValidator.validateSource('Renegade');
        RI_ApiRequestValidator.validateSource('Agency Height');
    }

    @IsTest
    static void validateSource_invalid_throws() {
        try {
            RI_ApiRequestValidator.validateSource('Wholesale');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateSource_missing_throws() {
        try {
            RI_ApiRequestValidator.validateSource(null);
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateStateCode_null_isFine() {
        RI_ApiRequestValidator.validateStateCode(null);
    }

    @IsTest
    static void validateStateCode_valid_pass() {
        RI_ApiRequestValidator.validateStateCode('GA');
        RI_ApiRequestValidator.validateStateCode('ca');
        RI_ApiRequestValidator.validateStateCode('DC');
    }

    @IsTest
    static void validateStateCode_invalid_throws() {
        try {
            RI_ApiRequestValidator.validateStateCode('XZ');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateNaics_validRange_pass() {
        RI_ApiRequestValidator.validateNaics('123');
        RI_ApiRequestValidator.validateNaics('123456');
        RI_ApiRequestValidator.validateNaics(null);
    }

    @IsTest
    static void validateNaics_outOfRange_throws() {
        try {
            RI_ApiRequestValidator.validateNaics('12');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateNaics_nonDigit_throws() {
        try {
            RI_ApiRequestValidator.validateNaics('12ab34');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateRegulation_valid_pass() {
        RI_ApiRequestValidator.validateRegulation(null);
        RI_ApiRequestValidator.validateRegulation('Admitted');
        RI_ApiRequestValidator.validateRegulation('Non-Admitted');
    }

    @IsTest
    static void validateRegulation_invalid_throws() {
        try {
            RI_ApiRequestValidator.validateRegulation('Surplus');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateAppointmentType_valid_pass() {
        RI_ApiRequestValidator.validateAppointmentType(null);
        RI_ApiRequestValidator.validateAppointmentType('Wholesale');
        RI_ApiRequestValidator.validateAppointmentType('Direct');
        RI_ApiRequestValidator.validateAppointmentType('Just In Time');
    }

    @IsTest
    static void validateAppointmentType_invalid_throws() {
        try {
            RI_ApiRequestValidator.validateAppointmentType('Retail');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateCarrierId_blank_throws() {
        try {
            RI_ApiRequestValidator.validateCarrierId('');
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateCarrierId_wrongLength_throws() {
        try {
            RI_ApiRequestValidator.validateCarrierId(
                String.valueOf(RI_TestUtility.getFakeId(Schema.Account.SObjectType)).substring(0, 10)
            );
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateCarrierId_wrongSObject_throws() {
        Id userId = UserInfo.getUserId();
        try {
            RI_ApiRequestValidator.validateCarrierId(userId);
            System.assert(false);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
    }

    @IsTest
    static void validateCarrierId_validAccountId_returnsParsed() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('CarrierForIdValidation');
        Id parsed = RI_ApiRequestValidator.validateCarrierId(carrier.Id);
        System.assertEquals(carrier.Id, parsed);
    }

    @IsTest
    static void validateScope_blankOrNull_defaultsToAvailable() {
        System.assertEquals('available', RI_ApiRequestValidator.validateScope(null));
        System.assertEquals('available', RI_ApiRequestValidator.validateScope(''));
        System.assertEquals('available', RI_ApiRequestValidator.validateScope('   '));
    }

    @IsTest
    static void validateScope_validValues_returnCanonical() {
        System.assertEquals('available', RI_ApiRequestValidator.validateScope('available'));
        System.assertEquals('mine', RI_ApiRequestValidator.validateScope('mine'));
    }

    @IsTest
    static void validateScope_caseInsensitive() {
        System.assertEquals('available', RI_ApiRequestValidator.validateScope('Available'));
        System.assertEquals('mine', RI_ApiRequestValidator.validateScope('MINE'));
        System.assertEquals('mine', RI_ApiRequestValidator.validateScope('Mine'));
    }

    @IsTest
    static void validateScope_invalid_throws() {
        try {
            RI_ApiRequestValidator.validateScope('all');
            System.assert(false, 'Expected ValidationException');
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
            System.assert(ve.getMessage().contains('Invalid scope'));
        }
    }

    @IsTest
    static void normalizeSearchText_blankOrNull_returnsNull() {
        System.assertEquals(null, RI_ApiRequestValidator.normalizeSearchText(null));
        System.assertEquals(null, RI_ApiRequestValidator.normalizeSearchText(''));
        System.assertEquals(null, RI_ApiRequestValidator.normalizeSearchText('   '));
    }

    @IsTest
    static void normalizeSearchText_trimsSurroundingWhitespace() {
        System.assertEquals('Safeco', RI_ApiRequestValidator.normalizeSearchText('  Safeco  '));
    }

    @IsTest
    static void normalizeSearchText_tooLong_throws() {
        String tooLong = 'a'.repeat(RI_ApiRequestValidator.SEARCH_TEXT_MAX_LENGTH + 1);
        try {
            RI_ApiRequestValidator.normalizeSearchText(tooLong);
            System.assert(false, 'Expected ValidationException');
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
            System.assert(ve.getMessage().contains('searchText'));
        }
    }

    @IsTest
    static void normalizeSearchText_atMaxLength_passes() {
        String atMax = 'a'.repeat(RI_ApiRequestValidator.SEARCH_TEXT_MAX_LENGTH);
        System.assertEquals(atMax, RI_ApiRequestValidator.normalizeSearchText(atMax));
    }

    @IsTest
    static void assertAuthorizedForSource_stub_noOp() {
        RI_ApiRequestValidator.assertAuthorizedForSource('Renegade');
        RI_ApiRequestValidator.assertAuthorizedForSource('Agency Height');
    }
}
