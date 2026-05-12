@IsTest
private class RI_CapValidationException_TEST {
    @IsTest
    static void exposesConstructedErrorList() {
        List<RI_CapValidationException.ValidationError> errors = new List<RI_CapValidationException.ValidationError>{
            new RI_CapValidationException.ValidationError(
                RI_CapErrorCode.MISSING_REQUIRED_FIELD,
                'account.firstName is required',
                'account.firstName'
            ),
            new RI_CapValidationException.ValidationError(
                RI_CapErrorCode.MISSING_LOB_BLOCK,
                'policies[0].vehicles[] must have at least one entry',
                new List<String>{ 'policies[0].vehicles' }
            )
        };
        RI_CapValidationException ex = new RI_CapValidationException(errors);
        List<RI_CapValidationException.ValidationError> retrieved = ex.getValidationErrors();
        System.assertEquals(2, retrieved.size(), 'should round-trip both errors');
        System.assertEquals(RI_CapErrorCode.MISSING_REQUIRED_FIELD, retrieved[0].code);
        System.assertEquals('account.firstName', retrieved[0].fields[0]);
        System.assertEquals(RI_CapErrorCode.MISSING_LOB_BLOCK, retrieved[1].code);
    }

    @IsTest
    static void summaryMessageJoinsIndividualErrors() {
        List<RI_CapValidationException.ValidationError> errors = new List<RI_CapValidationException.ValidationError>{
            new RI_CapValidationException.ValidationError('A', 'first error', ''),
            new RI_CapValidationException.ValidationError('B', 'second error', '')
        };
        RI_CapValidationException ex = new RI_CapValidationException(errors);
        String msg = ex.getMessage();
        System.assert(msg.contains('first error'), 'message should include each error: ' + msg);
        System.assert(msg.contains('second error'), 'message should include each error: ' + msg);
    }

    @IsTest
    static void emptyOrNullErrorListDoesNotCrash() {
        RI_CapValidationException ex = new RI_CapValidationException(
            new List<RI_CapValidationException.ValidationError>()
        );
        System.assertEquals(0, ex.getValidationErrors().size());
        System.assert(String.isNotBlank(ex.getMessage()), 'should still have a fallback message');
    }

    @IsTest
    static void singleFieldPathConstructorWrapsToList() {
        RI_CapValidationException.ValidationError e = new RI_CapValidationException.ValidationError(
            'CODE',
            'msg',
            'a.b.c'
        );
        System.assertEquals(1, e.fields.size());
        System.assertEquals('a.b.c', e.fields[0]);
    }

    @IsTest
    static void nullFieldsListIsCoercedToEmptyList() {
        RI_CapValidationException.ValidationError e = new RI_CapValidationException.ValidationError(
            'CODE',
            'msg',
            (List<String>) null
        );
        System.assertNotEquals(null, e.fields, 'null fields[] should be coerced to empty list');
        System.assertEquals(0, e.fields.size());
    }
}
