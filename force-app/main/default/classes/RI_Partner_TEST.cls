/**
 * @description Test class for RI_Partner
 * @author Sushant Babu Luitel
 * @date 2025-06-18
 */
@isTest
public class RI_Partner_TEST {
    /**
     * @description Test method for checking trigger for partner claim status update
     */
    @IsTest
    static void checkTriggerForPartnerClaimStatusUpdate() {
        Partner__c partner = RI_TestUtility.createPartner();
        partner.Name = 'Test Partner';
        partner.Partner_Bank__c = true;
        Test.startTest();
        insert partner;
        Test.stopTest();

        partner = [SELECT Id, Claim_Status__c, OwnerId FROM Partner__c WHERE Id = :partner.Id];
        System.assertEquals(
            'Unclaimed',
            partner.Claim_Status__c,
            'Partner should be unclaimed when Partner_Bank__c is false'
        );
    }

    /**
     * @description Test method for checking trigger for partner unclaim
     */
    @IsTest
    static void checkTriggerForPartnerUnclaim() {
        Partner__c partner = RI_TestUtility.createPartner();
        partner.Name = 'Test Partner For Unclaim';
        partner.Partner_Bank__c = true;
        partner.Stage__c = 'Inactive';
        insert partner;

        Test.startTest();
        Partner__c partnerCreated = [
            SELECT Id, Claim_Status__c, OwnerId, Stage__c
            FROM Partner__c
            WHERE Name = 'Test Partner For Unclaim'
        ];
        partnerCreated.Claim_Status__c = 'Claimed';
        update partnerCreated;
        partnerCreated.Stage__c = 'Dropped';
        update partnerCreated;
        Test.stopTest();

        User systemUser = [
            SELECT Id, ProfileId, Profile.Name, Name
            FROM User
            WHERE Profile.Name = 'System Administrator' AND Name = 'Renegade System'
            LIMIT 1
        ];

        Partner__c partnerUpdated = [
            SELECT Id, Claim_Status__c, OwnerId, Stage__c
            FROM Partner__c
            WHERE Name = 'Test Partner For Unclaim'
        ];
        System.assertEquals(
            'Unclaimed',
            partnerUpdated.Claim_Status__c,
            'Partner should be unclaimed when Partner_Bank__c is true and Stage is Dropped'
        );
        System.assertEquals(
            systemUser.Id,
            partnerUpdated.OwnerId,
            'Partner owner should be Renegade System when Partner_Bank__c is true and Stage is Dropped'
        );
        System.assertEquals(
            'Nurturing',
            partnerUpdated.Stage__c,
            'Partner stage should be Nurturing when Partner_Bank__c is true and Stage is Dropped'
        );
    }
}
