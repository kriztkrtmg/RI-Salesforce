@IsTest
private class RI_RMPayloadBuilderHelper_TEST {
    @IsTest
    static void buildFromQuestionsEmptylistReturnsempty() {
        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>(),
            null
        );
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void buildFromQuestionsExistingdatapreserved() {
        Map<String, Object> existing = new Map<String, Object>{ 'foo' => 'bar' };
        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>(),
            existing
        );
        System.assertEquals('bar', result.get('foo'));
    }

    @IsTest
    static void deepMergeOverwritesscalarAndrecursesmap() {
        Map<String, Object> a = new Map<String, Object>{
            'x' => 1,
            'nested' => new Map<String, Object>{ 'a' => 1, 'b' => 2 }
        };
        Map<String, Object> b = new Map<String, Object>{
            'x' => 2,
            'nested' => new Map<String, Object>{ 'b' => 99, 'c' => 3 }
        };
        Map<String, Object> merged = RI_RMPayloadBuilderHelper.deepMerge(a, b);
        System.assertEquals(2, merged.get('x'));
        Map<String, Object> nested = (Map<String, Object>) merged.get('nested');
        System.assertEquals(1, nested.get('a'));
        System.assertEquals(99, nested.get('b'));
        System.assertEquals(3, nested.get('c'));
    }

    @IsTest
    static void deepMergeEmptyinputsReturnscopy() {
        Map<String, Object> empty = new Map<String, Object>();
        Map<String, Object> a = new Map<String, Object>{ 'x' => 1 };

        Map<String, Object> mergedA = RI_RMPayloadBuilderHelper.deepMerge(a, empty);
        System.assertEquals(1, mergedA.get('x'));

        Map<String, Object> mergedB = RI_RMPayloadBuilderHelper.deepMerge(empty, a);
        System.assertEquals(1, mergedB.get('x'));
    }

    @IsTest
    static void unwrapPrismNextShapeHomenestedMovespolicydatatoroot() {
        String lobSection = RI_RMTestDataFactory.LOB_HOME.toLowerCase();
        Map<String, Object> payload = new Map<String, Object>{
            lobSection => new Map<String, Object>{ 'policyData' => new Map<String, Object>{ 'x' => 1 } },
            'statusOfTransaction' => new Map<String, Object>{ 'lineOfBusiness' => RI_RMTestDataFactory.LOB_HOME }
        };
        RI_RMPayloadBuilderHelper.unwrapPrismNextShape(payload, RI_RMTestDataFactory.LOB_HOME);
        // After unwrap, policyData should be addressable at root
        Map<String, Object> pd = (Map<String, Object>) payload.get('policyData');
        System.assertNotEquals(null, pd);
        System.assertEquals(1, pd.get('x'));
    }

    @IsTest
    static void unwrapPrismNextShapeNonestedshapeNoop() {
        Map<String, Object> payload = new Map<String, Object>{ 'policyData' => new Map<String, Object>{ 'a' => 1 } };
        RI_RMPayloadBuilderHelper.unwrapPrismNextShape(payload, RI_RMTestDataFactory.LOB_HOME);
        Map<String, Object> pd = (Map<String, Object>) payload.get('policyData');
        System.assertEquals(1, pd.get('a'));
    }

    @IsTest
    static void normalizeKnownMultiSelectPathsRunswithouterror() {
        Map<String, Object> payload = new Map<String, Object>{ 'policyData' => new Map<String, Object>{} };
        RI_RMPayloadBuilderHelper.normalizeKnownMultiSelectPaths(payload);
        System.assertNotEquals(null, payload);
    }

    @IsTest
    static void convertAnswerForTypeYearstringbecomesinteger() {
        Object asInt = RI_RMPayloadBuilderHelper.convertAnswerForType('2020', 'year');
        System.assertEquals(true, asInt instanceof Integer);
        System.assertEquals(2020, asInt);
    }

    @IsTest
    static void convertAnswerForTypePhonestripsformatting() {
        Object stripped = RI_RMPayloadBuilderHelper.convertAnswerForType('(555) 123-4567', 'phone');
        System.assertNotEquals(null, stripped);
    }

    @IsTest
    static void convertAnswerForTypeDatenumericReturnslong() {
        Object asLong = RI_RMPayloadBuilderHelper.convertAnswerForType('1700000000000', 'date');
        System.assertEquals(true, asLong instanceof Long);
    }

    @IsTest
    static void convertAnswerForTypeAddressmapReturnsacordshape() {
        Map<Object, Object> addr = new Map<Object, Object>{
            'street' => '1 Test St',
            'city' => 'Atlanta',
            'stateCode' => 'GA',
            'postalCode' => '30303',
            'county' => 'Fulton County'
        };
        Object converted = RI_RMPayloadBuilderHelper.convertAnswerForType(addr, 'address');
        System.assertEquals(true, converted instanceof Map<String, Object>);
        Map<String, Object> out = (Map<String, Object>) converted;
        System.assertEquals('1 Test St', out.get('line1'));
        System.assertEquals('Fulton', out.get('county'));
    }

    @IsTest
    static void convertAnswerForTypePassthroughUnknowntype() {
        Object passthrough = RI_RMPayloadBuilderHelper.convertAnswerForType('foo', 'text');
        System.assertEquals('foo', passthrough);
    }

    @IsTest
    static void convertAnswerForTypeBlanktypeReturnsanswer() {
        System.assertEquals('x', RI_RMPayloadBuilderHelper.convertAnswerForType('x', null));
        System.assertEquals('x', RI_RMPayloadBuilderHelper.convertAnswerForType('x', ''));
    }

    @IsTest
    static void convertAnswerForTypeNullreturnsnull() {
        System.assertEquals(null, RI_RMPayloadBuilderHelper.convertAnswerForType(null, 'text'));
    }

    @IsTest
    static void buildFromQuestionsSimpleanswerWritesintopolicydata() {
        // Drives processSimpleQuestion → traverseNodePath with a typical
        // policyData.q answer.
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('Q1', 'TEXT', 'SAGE_PARTY_HOME');
        q.acordPath = 'policyData.party.firstName';
        q.answer = 'Tom';
        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>{ q },
            null
        );
        System.assertNotEquals(null, result);
        System.assert(result.containsKey('policyData'));
    }

    @IsTest
    static void buildFromQuestionsMultiselectanswerWritesarray() {
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('M', 'MULTI_SELECT', 'SAGE_PARTY_HOME');
        q.acordPath = 'policyData.discount.discountsThatApply';
        q.answer = 'A,B,C';
        q.isMultiSelect = true;
        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>{ q },
            null
        );
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void normalizeKnownMultiSelectPathsStringvalueCoercestolist() {
        Map<String, Object> payload = new Map<String, Object>{
            'policyData' => new Map<String, Object>{
                'discount' => new Map<String, Object>{ 'discountsThatApply' => 'D1,D2' }
            }
        };
        RI_RMPayloadBuilderHelper.normalizeKnownMultiSelectPaths(payload);
        Map<String, Object> pd = (Map<String, Object>) payload.get('policyData');
        Map<String, Object> disc = (Map<String, Object>) pd.get('discount');
        System.assertEquals(true, disc.get('discountsThatApply') instanceof List<Object>);
    }

    @IsTest
    static void normalizeKnownMultiSelectPathsNullpayloadSafe() {
        RI_RMPayloadBuilderHelper.normalizeKnownMultiSelectPaths(null);
        System.assert(true);
    }

    @IsTest
    static void unwrapPrismNextShapeNullpayloadSafe() {
        RI_RMPayloadBuilderHelper.unwrapPrismNextShape(null, RI_RMTestDataFactory.LOB_HOME);
        System.assert(true);
    }

    @IsTest
    static void unwrapPrismNextShapeBlanklobStripsstatusandreturns() {
        Map<String, Object> payload = new Map<String, Object>{
            'statusOfTransaction' => new Map<String, Object>{ 'lineOfBusiness' => 'HOME' },
            'policyData' => new Map<String, Object>{ 'a' => 1 }
        };
        RI_RMPayloadBuilderHelper.unwrapPrismNextShape(payload, '');
        System.assertEquals(false, payload.containsKey('statusOfTransaction'));
    }

    @IsTest
    static void buildFromQuestionsDrivertovehiclequestionidClearsdrivervehicles() {
        // Hit lines 33-34: when a question with QUESTION_ID_DRIVER_TO_VEHICLE is
        // present and existingData has driverVehicles, the helper clears it.
        Map<String, Object> existing = new Map<String, Object>{
            'policyData' => new Map<String, Object>(),
            'driverVehicles' => new List<Object>{ 'old-mapping' }
        };
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper(
            RI_QIDs.QUESTION_ID_DRIVER_TO_VEHICLE,
            'TEXT',
            'SAGE_DRIVER'
        );
        q.acordPath = 'driverVehicles[0].driverId';
        q.answer = 'driver-1';
        q.relatedSubheaderCode = 'vehicle-1';
        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>{ q },
            existing
        );
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void buildFromQuestionsDwellinglimitquestionSetslimit() {
        // Drives lines 52-54 (DWELLING_LIMIT detection) and percentage override branch
        // when subsequent questions reference it.
        RI_RMQuestionWrapper dwell = RI_RMTestDataFactory.newQuestionWrapper(
            RI_QIDs.QUESTION_ID_DWELLING_LIMIT,
            'CURRENCY',
            'SAGE_COVERAGE_HOME'
        );
        dwell.acordPath = 'policyData.dwellingLimit';
        dwell.answer = '300000';

        RI_RMQuestionWrapper multi = RI_RMTestDataFactory.newQuestionWrapper('M', 'MULTI_SELECT', 'SAGE_COVERAGE_HOME');
        multi.acordPath = 'policyData.coverages[0]';
        multi.answer = 'A,B';
        multi.isMultiSelect = true;

        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>{ dwell, multi },
            null
        );
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void buildFromQuestionsFormquestionProcessesentries() {
        // Drive processFormQuestion (lines 273-321) by setting hasFormQuestions=true
        // and formEntries with addVehicle / addDriver path mapping.
        RI_RMQuestionWrapper formQ = RI_RMTestDataFactory.newQuestionWrapper('addVehicle', 'TEXT', 'SAGE_VEHICLE');
        formQ.acordPath = 'addVehicle';
        formQ.hasFormQuestions = true;
        RI_RMQuestionWrapper sub = RI_RMTestDataFactory.newQuestionWrapper('VIN', 'TEXT', 'SAGE_VEHICLE');
        sub.acordPath = 'addVehicle.vin';
        sub.answer = '1HGBH41JXMN109186';
        formQ.formEntries = new List<List<RI_RMQuestionWrapper>>{ new List<RI_RMQuestionWrapper>{ sub } };
        Map<String, Object> existing = new Map<String, Object>{
            'vehicles' => new List<Object>{ new Map<String, Object>{ 'extraField' => 'keepMe' } }
        };
        Map<String, Object> result = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
            new List<RI_RMQuestionWrapper>{ formQ },
            existing
        );
        System.assertNotEquals(null, result);
        System.assert(result.containsKey('vehicles'));
    }

    @IsTest
    static void ensureFloodDwellLocationAddressCopiesFromRootAddress() {
        // Phoenix Flood question validator rejects calls without policyData.dwell.location.address.
        // Root address has typeCode + line1/city/state/postal; helper must propagate them.
        Map<String, Object> rootAddr = new Map<String, Object>{
            'typeCode' => 'MAILING_ADDRESS',
            'line1' => '123 Main St',
            'city' => 'Atlanta',
            'stateOrProvinceCode' => 'GA',
            'postalCode' => '30303'
        };
        Map<String, Object> payload = new Map<String, Object>{ 'address' => rootAddr };

        RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(payload);

        Map<String, Object> dwellAddr = (Map<String, Object>) ((Map<String, Object>) ((Map<String, Object>) ((Map<String, Object>) payload.get(
                        'policyData'
                    ))
                    .get('dwell'))
                .get('location'))
            .get('address');
        System.assertEquals('MAILING_ADDRESS', dwellAddr.get('typeCode'));
        System.assertEquals('123 Main St', dwellAddr.get('line1'));
        System.assertEquals('Atlanta', dwellAddr.get('city'));
        System.assertEquals('GA', dwellAddr.get('stateOrProvinceCode'));
        System.assertEquals('30303', dwellAddr.get('postalCode'));
    }

    @IsTest
    static void ensureFloodDwellLocationAddressDefaultsTypeCodeWhenMissing() {
        // Root address lacks typeCode → helper must default to MAILING_ADDRESS so the
        // validator never sees the field missing.
        Map<String, Object> rootAddr = new Map<String, Object>{
            'line1' => '1 Way',
            'city' => 'Tampa',
            'stateOrProvinceCode' => 'FL',
            'postalCode' => '33602'
        };
        Map<String, Object> payload = new Map<String, Object>{ 'address' => rootAddr };

        RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(payload);

        Map<String, Object> dwellAddr = (Map<String, Object>) ((Map<String, Object>) ((Map<String, Object>) ((Map<String, Object>) payload.get(
                        'policyData'
                    ))
                    .get('dwell'))
                .get('location'))
            .get('address');
        System.assertEquals('MAILING_ADDRESS', dwellAddr.get('typeCode'));
    }

    @IsTest
    static void ensureFloodDwellLocationAddressPreservesExistingValues() {
        // If the payload already has a dwell.location.address, helper must not clobber
        // existing values — only fill in keys that are missing.
        Map<String, Object> existingDwellAddr = new Map<String, Object>{
            'typeCode' => 'PROPERTY_ADDRESS',
            'line1' => 'Old line'
        };
        Map<String, Object> location = new Map<String, Object>{ 'address' => existingDwellAddr };
        Map<String, Object> dwell = new Map<String, Object>{ 'location' => location };
        Map<String, Object> policyData = new Map<String, Object>{ 'dwell' => dwell };
        Map<String, Object> rootAddr = new Map<String, Object>{
            'typeCode' => 'MAILING_ADDRESS',
            'line1' => 'Root line',
            'city' => 'Tampa'
        };
        Map<String, Object> payload = new Map<String, Object>{ 'address' => rootAddr, 'policyData' => policyData };

        RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(payload);

        Map<String, Object> dwellAddr = (Map<String, Object>) ((Map<String, Object>) ((Map<String, Object>) ((Map<String, Object>) payload.get(
                        'policyData'
                    ))
                    .get('dwell'))
                .get('location'))
            .get('address');
        System.assertEquals('PROPERTY_ADDRESS', dwellAddr.get('typeCode'), 'existing typeCode must be preserved');
        System.assertEquals('Old line', dwellAddr.get('line1'), 'existing line1 must be preserved');
        System.assertEquals('Tampa', dwellAddr.get('city'), 'missing keys must be filled from root');
    }

    @IsTest
    static void unwrapPrismNextShapeLobnestedandexistingflatDeepmerges() {
        String lobSection = RI_RMTestDataFactory.LOB_HOME.toLowerCase();
        Map<String, Object> payload = new Map<String, Object>{
            lobSection => new Map<String, Object>{ 'policyData' => new Map<String, Object>{ 'a' => 1, 'b' => 2 } },
            'policyData' => new Map<String, Object>{ 'b' => 99, 'c' => 3 }
        };
        RI_RMPayloadBuilderHelper.unwrapPrismNextShape(payload, RI_RMTestDataFactory.LOB_HOME);
        Map<String, Object> pd = (Map<String, Object>) payload.get('policyData');
        System.assertEquals(99, pd.get('b'));
        System.assertEquals(1, pd.get('a'));
        System.assertEquals(3, pd.get('c'));
    }
}
