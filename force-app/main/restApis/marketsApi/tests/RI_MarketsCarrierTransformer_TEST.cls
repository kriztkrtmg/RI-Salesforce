/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-26-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_MarketsCarrierTransformer_TEST {
    private static Account buildCarrier() {
        Account acct = new Account(
            Name = 'Safeco',
            Logo_URL__c = 'https://cdn.example.com/safeco.png',
            Regulation__c = 'Admitted;Non-Admitted',
            AH_Appointment_Type__c = 'Just In Time',
            AMBest_Rating__c = 'A',
            Carrier_Portal_URL__c = 'https://portal.safeco.com',
            Tags__c = 'preferred, fast-quote,preferred'
        );
        acct.Id = '001000000000001AAA';
        return acct;
    }

    private static Carrier_Attribute__c buildAppetite() {
        Carrier_Attribute__c row = new Carrier_Attribute__c(
            State__c = 'GA',
            Appointed_LOBs__c = 'Homeowners',
            Sub_LOBs__c = 'HO3',
            Regulation__c = 'Admitted',
            Tags__c = 'coastal-ok',
            Commission_Percent__c = '12-15%',
            Eligible_NAICS__c = '484110, 484121, 484121',
            Turnaround_Time__c = 48,
            Min_Years_In_Business__c = 2,
            Last_Reviewed__c = Date.newInstance(2026, 4, 30),
            Appointment_Status__c = 'Active'
        );
        row.Id = RI_TestUtility.getFakeId(Carrier_Attribute__c.SObjectType);
        return row;
    }

    @IsTest
    static void toCarrierSummary_mapsAllFields_appointmentsOmittedWhenNull() {
        Account acct = buildCarrier();

        RI_MarketsCarrierDTO.CarrierSummary dto = RI_MarketsCarrierTransformer.toCarrierSummary(acct, null);

        System.assertEquals('Safeco', dto.name);
        System.assertEquals('https://cdn.example.com/safeco.png', dto.logoUrl);
        System.assertEquals(2, dto.regulation.size());
        System.assertEquals('Admitted', dto.regulation[0]);
        System.assertEquals('Non-Admitted', dto.regulation[1]);
        System.assertEquals('Just In Time', dto.appointmentType);
        System.assertEquals('A', dto.amBestRating);
        System.assertEquals('https://portal.safeco.com', dto.portalLink);
        System.assertEquals(2, dto.tags.size(), 'Tags should dedupe');
        System.assertEquals(null, dto.appointments, 'Null appointments → null property (omitted on serialize)');
    }

    @IsTest
    static void toCarrierSummary_emptyAppointments_returnsNull() {
        RI_MarketsCarrierDTO.CarrierSummary dto = RI_MarketsCarrierTransformer.toCarrierSummary(
            buildCarrier(),
            new List<Appointment__c>()
        );
        System.assertEquals(null, dto.appointments);
    }

    @IsTest
    static void toCarrier_includesAppetites() {
        Account acct = buildCarrier();
        Carrier_Attribute__c row = buildAppetite();

        RI_MarketsCarrierDTO.Carrier dto = RI_MarketsCarrierTransformer.toCarrier(
            acct,
            new List<Carrier_Attribute__c>{ row },
            null
        );

        System.assertEquals('Safeco', dto.name);
        System.assertEquals(1, dto.appetites.size());
        System.assertEquals('GA', dto.appetites[0].state);
        System.assertEquals('Homeowners', dto.appetites[0].lineOfBusiness);
    }

    @IsTest
    static void toCarrier_nullAppetites_emitsEmptyList() {
        RI_MarketsCarrierDTO.Carrier dto = RI_MarketsCarrierTransformer.toCarrier(buildCarrier(), null, null);
        System.assertEquals(0, dto.appetites.size());
    }

    @IsTest
    static void toAppetite_mapsAllFields() {
        RI_MarketsCarrierDTO.Appetite dto = RI_MarketsCarrierTransformer.toAppetite(buildAppetite());

        System.assertEquals('GA', dto.state);
        System.assertEquals('Homeowners', dto.lineOfBusiness);
        System.assertEquals('HO3', dto.subLineOfBusiness);
        System.assertEquals(1, dto.regulation.size());
        System.assertEquals('Admitted', dto.regulation[0]);
        System.assertEquals('12-15%', dto.commissionRange);
        System.assertEquals(2, dto.eligibleNaics.size(), 'NAICS should dedupe');
        System.assertEquals('484110', dto.eligibleNaics[0]);
        System.assertEquals('484121', dto.eligibleNaics[1]);
        System.assertEquals(48, dto.turnaroundTime);
        System.assertEquals(2, dto.minYearsInBusiness);
        System.assertEquals(Date.newInstance(2026, 4, 30), dto.lastReviewed);
        System.assertEquals('Active', dto.appointmentStatus);
    }

    @IsTest
    static void expandAppointments_multiState_oneEntryPerState() {
        Appointment__c appt = new Appointment__c(
            State__c = 'GA;CA;FL',
            Carrier_Appointment_Status__c = 'Completed; Appointed'
        );
        List<RI_MarketsCarrierDTO.CarrierAppointment> entries = RI_MarketsCarrierTransformer.expandAppointments(
            new List<Appointment__c>{ appt }
        );

        System.assertEquals(3, entries.size());
        System.assertEquals('GA', entries[0].state);
        System.assertEquals('Completed; Appointed', entries[0].status);
        System.assertEquals('CA', entries[1].state);
        System.assertEquals('FL', entries[2].state);
    }

    @IsTest
    static void expandAppointments_blankState_skipped() {
        Appointment__c appt = new Appointment__c(State__c = null, Carrier_Appointment_Status__c = 'Initiated');
        List<RI_MarketsCarrierDTO.CarrierAppointment> entries = RI_MarketsCarrierTransformer.expandAppointments(
            new List<Appointment__c>{ appt }
        );
        System.assertEquals(null, entries);
    }

    @IsTest
    static void expandAppointments_nullInput_returnsNull() {
        System.assertEquals(null, RI_MarketsCarrierTransformer.expandAppointments(null));
        System.assertEquals(null, RI_MarketsCarrierTransformer.expandAppointments(new List<Appointment__c>()));
    }
}
