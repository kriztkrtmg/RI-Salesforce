/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-26-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_MarketsCarrierService_TEST {
    private static final String AH_USER_ID = 'ah-user-49281';

    @IsTest
    static void listCarriers_returnsAhCarriersOnly() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        Account rngOnly = RI_MarketsApiTestDataFactory.insertCarrier('RNGOnly');

        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(
            progressive.Id,
            'GA',
            'Business Automobile',
            'Agency Height',
            'Active'
        );
        RI_MarketsApiTestDataFactory.insertAppetite(rngOnly.Id, 'GA', 'Homeowners', 'Renegade', 'Active');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'available',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(2, page.pageInfo.total, 'rngOnly should be excluded from AH list');
        System.assertEquals(2, page.carriers.size());
        Set<String> names = new Set<String>();
        for (RI_MarketsCarrierDTO.CarrierSummary c : page.carriers) {
            names.add(c.name);
        }
        System.assert(names.contains('Safeco'));
        System.assert(names.contains('Progressive'));
        System.assert(!names.contains('RNGOnly'));
    }

    @IsTest
    static void listCarriers_inactiveAppetites_excluded() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account suspended = RI_MarketsApiTestDataFactory.insertCarrier('SuspendedCarrier');
        RI_MarketsApiTestDataFactory.insertAppetite(suspended.Id, 'GA', 'Homeowners', 'Agency Height', 'Suspended');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'available',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(0, page.pageInfo.total);
    }

    @IsTest
    static void listCarriers_pagination_offsetAndSizeRespected() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        List<Carrier_Attribute__c> appetites = new List<Carrier_Attribute__c>();
        for (Integer i = 0; i < 5; i++) {
            Account c = RI_MarketsApiTestDataFactory.insertCarrier('Carrier-' + String.valueOf(i).leftPad(2, '0'));
            appetites.add(
                RI_MarketsApiTestDataFactory.buildAppetite(c.Id, 'GA', 'Homeowners', 'Agency Height', 'Active')
            );
        }
        insert appetites;

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'available',
            new RI_PageRequest(2, 2)
        );
        Test.stopTest();

        System.assertEquals(5, page.pageInfo.total);
        System.assertEquals(2, page.carriers.size());
        System.assertEquals(2, page.pageInfo.offset);
        System.assertEquals(2, page.pageInfo.size);
        System.assertEquals(true, page.pageInfo.hasMore);
    }

    @IsTest
    static void listCarriers_withAgentId_includesAppointments() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', AH_USER_ID);
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, carrier.Id, 'GA;CA', 'Completed; Appointed');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            AH_USER_ID,
            'available',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(1, page.carriers.size());
        System.assertEquals(2, page.carriers[0].appointments.size(), 'GA;CA expands to two entries');
        System.assertEquals('Completed; Appointed', page.carriers[0].appointments[0].status);
    }

    @IsTest
    static void listCarriers_unresolvedAgent_appointmentsOmitted() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            'unknown-user-99',
            'available',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(1, page.carriers.size());
        System.assertEquals(null, page.carriers[0].appointments, 'Unresolved agent → no appointments');
    }

    @IsTest
    static void listCarriers_mineScope_filtersToAppointedCarriers() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        Account travelers = RI_MarketsApiTestDataFactory.insertCarrier('Travelers');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(
            progressive.Id,
            'GA',
            'Business Automobile',
            'Agency Height',
            'Active'
        );
        RI_MarketsApiTestDataFactory.insertAppetite(travelers.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', AH_USER_ID);
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, safeco.Id, 'GA', 'Completed; Appointed');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, progressive.Id, 'FL', 'Completed; Terminated');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            AH_USER_ID,
            'mine',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(2, page.pageInfo.total, 'Only carriers with an appointment for the agent count');
        System.assertEquals(2, page.carriers.size());
        Set<String> names = new Set<String>();
        for (RI_MarketsCarrierDTO.CarrierSummary c : page.carriers) {
            names.add(c.name);
        }
        System.assert(names.contains('Safeco'));
        System.assert(names.contains('Progressive'), 'Appointment status (Terminated) is ignored — presence is enough');
        System.assert(!names.contains('Travelers'), 'No appointment → not in My Carriers');
    }

    @IsTest
    static void listCarriers_mineScope_unresolvedAgent_emptyPage() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage pageMissing = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'mine',
            new RI_PageRequest(0, 25)
        );
        RI_MarketsCarrierDTO.CarrierListPage pageUnknown = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            'unknown-user-99',
            'mine',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(0, pageMissing.pageInfo.total);
        System.assertEquals(0, pageMissing.carriers.size());
        System.assertEquals(false, pageMissing.pageInfo.hasMore);
        System.assertEquals(0, pageUnknown.pageInfo.total);
        System.assertEquals(0, pageUnknown.carriers.size());
    }

    @IsTest
    static void listCarriers_mineScope_intersectsWithSource() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account ahCarrier = RI_MarketsApiTestDataFactory.insertCarrier('AHOnly');
        Account rngCarrier = RI_MarketsApiTestDataFactory.insertCarrier('RNGOnly');
        RI_MarketsApiTestDataFactory.insertAppetite(ahCarrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(rngCarrier.Id, 'GA', 'Homeowners', 'Renegade', 'Active');

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', AH_USER_ID);
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, ahCarrier.Id, 'GA', 'Completed; Appointed');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, rngCarrier.Id, 'GA', 'Completed; Appointed');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage ahPage = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            AH_USER_ID,
            'mine',
            new RI_PageRequest(0, 25)
        );
        RI_MarketsCarrierDTO.CarrierListPage rngPage = RI_MarketsCarrierService.listCarriers(
            'Renegade',
            AH_USER_ID,
            'mine',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(1, ahPage.pageInfo.total);
        System.assertEquals('AHOnly', ahPage.carriers[0].name);
        System.assertEquals(1, rngPage.pageInfo.total);
        System.assertEquals('RNGOnly', rngPage.carriers[0].name);
    }

    @IsTest
    static void listCarriers_mineScope_pagination_offsetAndSize() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', AH_USER_ID);
        List<Carrier_Attribute__c> appetites = new List<Carrier_Attribute__c>();
        List<Appointment__c> appointments = new List<Appointment__c>();
        for (Integer i = 0; i < 3; i++) {
            Account c = RI_MarketsApiTestDataFactory.insertCarrier('MineCarrier-' + String.valueOf(i).leftPad(2, '0'));
            appetites.add(
                RI_MarketsApiTestDataFactory.buildAppetite(c.Id, 'GA', 'Homeowners', 'Agency Height', 'Active')
            );
            Appointment__c appt = new Appointment__c();
            appt.Agent__c = agent.Id;
            appt.Carrier__c = c.Id;
            appt.State__c = 'GA';
            appt.Carrier_Appointment_Status__c = 'Completed; Appointed';
            appointments.add(appt);
        }
        insert appetites;
        insert appointments;

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage firstPage = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            AH_USER_ID,
            'mine',
            new RI_PageRequest(0, 2)
        );
        RI_MarketsCarrierDTO.CarrierListPage secondPage = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            AH_USER_ID,
            'mine',
            new RI_PageRequest(2, 2)
        );
        Test.stopTest();

        System.assertEquals(3, firstPage.pageInfo.total);
        System.assertEquals(2, firstPage.carriers.size());
        System.assertEquals(true, firstPage.pageInfo.hasMore);
        System.assertEquals(3, secondPage.pageInfo.total);
        System.assertEquals(1, secondPage.carriers.size());
        System.assertEquals(false, secondPage.pageInfo.hasMore);
    }

    @IsTest
    static void getCarrier_found_returnsFullFootprint() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'FL', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'TX', 'Homeowners', 'Renegade', 'Active');

        Test.startTest();
        RI_MarketsCarrierDTO.Carrier result = RI_MarketsCarrierService.getCarrier(carrier.Id, 'Agency Height', null);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(2, result.appetites.size(), 'Renegade-source row excluded');
    }

    @IsTest
    static void getCarrier_wrongSource_returnsNull() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('RNGOnly');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Renegade', 'Active');

        Test.startTest();
        RI_MarketsCarrierDTO.Carrier result = RI_MarketsCarrierService.getCarrier(carrier.Id, 'Agency Height', null);
        Test.stopTest();

        System.assertEquals(null, result);
    }

    @IsTest
    static void searchCarriers_stateFilter() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'TX', 'Homeowners', 'Agency Height', 'Active');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.state = 'GA';

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals('Safeco', result.carriers[0].name);
    }

    @IsTest
    static void searchCarriers_lobFilter() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Personal Auto', 'Agency Height', 'Active');

        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Personal Auto', 'Agency Height', 'Active');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.lob = new List<String>{ 'Homeowners' };

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals('Safeco', result.carriers[0].name);
    }

    @IsTest
    static void searchCarriers_appointmentTypeAndAmBest_carrierLevelFilters() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        safeco.AH_Appointment_Type__c = 'Just In Time';
        safeco.AMBest_Rating__c = 'A';
        update safeco;

        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        progressive.AH_Appointment_Type__c = 'Direct';
        progressive.AMBest_Rating__c = 'B+';
        update progressive;

        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.appointmentType = 'Just In Time';
        req.amBest = new List<String>{ 'A', 'A+' };

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals('Safeco', result.carriers[0].name);
    }

    @IsTest
    static void searchCarriers_regulationAppetiteLevel() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');

        Carrier_Attribute__c admittedRow = RI_MarketsApiTestDataFactory.buildAppetite(
            safeco.Id,
            'GA',
            'Homeowners',
            'Agency Height',
            'Active'
        );
        admittedRow.Regulation__c = 'Admitted';
        insert admittedRow;

        Carrier_Attribute__c nonAdmittedRow = RI_MarketsApiTestDataFactory.buildAppetite(
            progressive.Id,
            'GA',
            'Homeowners',
            'Agency Height',
            'Active'
        );
        nonAdmittedRow.Regulation__c = 'Non-Admitted';
        insert nonAdmittedRow;

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.regulation = 'Non-Admitted';

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals('Progressive', result.carriers[0].name);
    }

    @IsTest
    static void searchCarriers_naicsExactMatch_emptyEligibleExcluded() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Carrier_Attribute__c emptyNaics = RI_MarketsApiTestDataFactory.buildAppetite(
            safeco.Id,
            'GA',
            'Homeowners',
            'Agency Height',
            'Active'
        );
        emptyNaics.Eligible_NAICS__c = '';
        insert emptyNaics;

        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        Carrier_Attribute__c progNaics = RI_MarketsApiTestDataFactory.buildAppetite(
            progressive.Id,
            'GA',
            'Business Automobile',
            'Agency Height',
            'Active'
        );
        progNaics.Eligible_NAICS__c = '484110, 484121, 484220';
        insert progNaics;

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.naics = '484121';

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals('Progressive', result.carriers[0].name);
    }

    @IsTest
    static void searchCarriers_noMatches_emptyList() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.state = 'WY';

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(0, result.carriers.size());
    }

    @IsTest
    static void searchCarriers_agentResolved_appointmentsAttached() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', AH_USER_ID);
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, carrier.Id, 'GA;FL', 'Completed; Appointed');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.agentId = AH_USER_ID;

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals(2, result.carriers[0].appointments.size());
    }

    @IsTest
    static void searchCarriers_mineScope_filtersToAppointedCarriers() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account appointed = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(appointed.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account unappointed = RI_MarketsApiTestDataFactory.insertCarrier('Hartford');
        RI_MarketsApiTestDataFactory.insertAppetite(unappointed.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', AH_USER_ID);
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, appointed.Id, 'GA', 'Appointed');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.scope = 'mine';
        req.agentId = AH_USER_ID;

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size(), 'scope=mine excludes the unappointed carrier');
        System.assertEquals(appointed.Id, result.carriers[0].id);
    }

    @IsTest
    static void searchCarriers_mineScope_unresolvedAgent_throws400() {
        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.scope = 'mine';
        req.agentId = 'no-such-agent';

        Test.startTest();
        try {
            RI_MarketsCarrierService.searchCarriers(req);
            System.assert(false, 'Expected a ValidationException for unresolved agent under scope=mine');
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            System.assertEquals(RI_ApiErrorCode.BAD_REQUEST, ve.httpCode);
        }
        Test.stopTest();
    }

    @IsTest
    static void listCarriers_searchText_filtersByNameOrTags() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        progressive.Tags__c = 'regional';
        update progressive;
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        // Name match
        RI_MarketsCarrierDTO.CarrierListPage byName = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'available',
            'Safe',
            new RI_PageRequest(0, 25)
        );
        // Tag match (Progressive's distinct 'regional' tag; name does not contain it)
        RI_MarketsCarrierDTO.CarrierListPage byTag = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'available',
            'regional',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(1, byName.pageInfo.total, 'name filter narrows total');
        System.assertEquals('Safeco', byName.carriers[0].name);
        System.assertEquals(1, byTag.pageInfo.total, 'tag filter narrows total');
        System.assertEquals('Progressive', byTag.carriers[0].name);
    }

    @IsTest
    static void listCarriers_blankSearchText_noFilter() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierListPage page = RI_MarketsCarrierService.listCarriers(
            'Agency Height',
            null,
            'available',
            '   ',
            new RI_PageRequest(0, 25)
        );
        Test.stopTest();

        System.assertEquals(2, page.pageInfo.total, 'blank/whitespace searchText applies no filter');
    }

    @IsTest
    static void searchCarriers_searchText_filtersByName() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        RI_MarketsSearchRequestDTO req = new RI_MarketsSearchRequestDTO();
        req.source = 'Agency Height';
        req.state = 'GA';
        req.searchText = 'Safe';

        Test.startTest();
        RI_MarketsCarrierDTO.CarrierSearchResult result = RI_MarketsCarrierService.searchCarriers(req);
        Test.stopTest();

        System.assertEquals(1, result.carriers.size());
        System.assertEquals('Safeco', result.carriers[0].name);
    }
}
