/**
 * Test data factory for the Markets REST API tests.
 *
 * Builders (buildXxx) return un-inserted SObjects so callers can tweak fields.
 * Inserters (insertXxx) commit and return inserted records.
 *
 * The carrier record type Carrier_Broker_Billing_Company is required; tests
 * call isSchemaPresent() and skip when missing so the suite stays safe to
 * deploy ahead of the AHP-55 schema migration in a fresh org.
 */
@IsTest
public class RI_MarketsApiTestDataFactory {
    public static final String SOURCE_AH = 'Agency Height';
    public static final String SOURCE_RNG = 'Renegade';

    public static Boolean isSchemaPresent() {
        Schema.DescribeSObjectResult acctDescribe = Account.SObjectType.getDescribe();
        if (!acctDescribe.getRecordTypeInfosByDeveloperName().containsKey('Carrier_Broker_Billing_Company')) {
            return false;
        }
        if (!acctDescribe.getRecordTypeInfosByDeveloperName().containsKey('Employee')) {
            return false;
        }
        return true;
    }

    public static Account insertCarrier(String name) {
        Account acct = RI_TestUtility.createCarrierAccount(name);
        acct.Logo_URL__c = 'https://cdn.renegadeinsurance.com/test/' + name.toLowerCase() + '.png';
        acct.Regulation__c = 'Admitted';
        acct.AH_Appointment_Type__c = 'Direct';
        acct.AMBest_Rating__c = 'A';
        acct.Carrier_Portal_URL__c = 'https://portal.' + name.toLowerCase() + '.com';
        acct.Tags__c = 'preferred,national';
        insert acct;
        return acct;
    }

    public static Account insertAgent(String name, String ahUserId) {
        Account acct = RI_TestUtility.createEmployeeAccount(name, UserInfo.getUserId());
        acct.Type = 'Employee';
        acct.AH_User_Id__c = ahUserId;
        insert acct;
        return acct;
    }

    public static Carrier_Attribute__c buildAppetite(
        Id carrierId,
        String stateCode,
        String lob,
        String source,
        String status
    ) {
        Carrier_Attribute__c row = new Carrier_Attribute__c();
        row.Carrier__c = carrierId;
        row.State__c = stateCode;
        row.Appointed_LOBs__c = lob;
        row.Source__c = source;
        row.Appointment_Status__c = status;
        row.Regulation__c = 'Admitted';
        row.Tags__c = 'fast-quote';
        row.Commission_Percent__c = '12-15%';
        row.Eligible_NAICS__c = '';
        row.Turnaround_Time__c = 24;
        row.Min_Years_In_Business__c = 2;
        row.Last_Reviewed__c = Date.today().addDays(-30);
        return row;
    }

    public static Carrier_Attribute__c insertAppetite(
        Id carrierId,
        String stateCode,
        String lob,
        String source,
        String status
    ) {
        Carrier_Attribute__c row = buildAppetite(carrierId, stateCode, lob, source, status);
        insert row;
        return row;
    }

    public static Appointment__c insertAppointment(Id agentId, Id carrierId, String stateCodes, String status) {
        Appointment__c appt = new Appointment__c();
        appt.Agent__c = agentId;
        appt.Carrier__c = carrierId;
        appt.State__c = stateCodes;
        appt.Carrier_Appointment_Status__c = status;
        insert appt;
        return appt;
    }
}
