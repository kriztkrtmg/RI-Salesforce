// Apex Controller for Proposal PDF Rendering and Emailing
public with sharing class RI_ProposalPDFController {
    public Account acct { get; set; }
    public VRNA__Policy__c policy { get; set; }
    public Account user { get; set; }
    public Contact contact { get; set; }

    //TODO run code scanner and fix all the issues and PMD issues
    //scripts/pipeline/codeScanner.sh force-app/main/smartProposal/classes/RI_ProposalPDFController.cls
    //Write unit tests for this class
    public String comparisonHtml { get; set; }

    @AuraEnabled
    public static void updateComparisonHtml(String policyId, String htmlContent) {
        VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, Smart_Proposal_Comparison__c = htmlContent);
        update policy;
    }

    public RI_ProposalPDFController() {
        String accountId = ApexPages.currentPage().getParameters().get('id');
        String policyId = ApexPages.currentPage().getParameters().get('policyId');

        if (policyId != null) {
            loadProposalData(accountId, policyId);
        }
    }
    //method to fetch user from policy
    private Account fetchUserFromPolicy(VRNA__Policy__c policy) {
        if (policy == null)
            return null;
        String sfUserId = policy.VRNA__Primary_Producer__c != null &&
            policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c != null
            ? policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c
            : policy.VRNA__Account_Manager__r.SF_18_Digit_User_ID__c;
        return sfUserId != null
            ? [
                  SELECT
                      Id,
                      Name,
                      VRNA__First_Name__c,
                      VRNA__Last_Name__c,
                      VRNA__Email__c,
                      Phone,
                      VRNA__Cell_Phone__c,
                      LinkedIn_Profile_URL__c,
                      Experience__c,
                      Approach__c,
                      Certifications__c,
                      Community_Involvement__c,
                      Expertise__c
                  FROM Account
                  WHERE VRNA__Producers_User_Record__c = :sfUserId
                  LIMIT 1
              ]
            : null;
    }

    private void loadProposalData(Id accountId, Id policyId) {
        policy = [
            SELECT
                Id,
                Name,
                VRNA__Expiration_Date__c,
                VRNA__Address_1__c,
                VRNA__Address_2__c,
                Comparison_Summary__c,
                VRNA__Department__c,
                VRNA__Account__c,
                OwnerId,
                VRNA__Primary_Producer__c,
                VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c,
                VRNA__Account_Manager__r.SF_18_Digit_User_ID__c,
                VRNA__Policy_Type__c,
                Smart_Proposal_Comparison__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        accountId = policy.VRNA__Account__c;
        System.debug('this is the account id: ' + accountId);
        System.debug('this is the policy id: ' + policyId);

        acct = [SELECT Id, Name, VRNA__Email__c FROM Account WHERE Id = :accountId LIMIT 1];

        List<Contact> contacts = [
            SELECT Id, Name, Email, Phone
            FROM Contact
            WHERE AccountId = :accountId
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];

        if (!contacts.isEmpty()) {
            contact = contacts[0];
        }

        comparisonHtml = policy.Comparison_Summary__c;

        user = fetchUserFromPolicy(policy);
    }

    // Send email with attached PDF per policy
    @AuraEnabled
    public static String sendProposalEmail(Id accountId, Id policyId) {
        //Account acct = [SELECT Name, VRNA__Email__c FROM Account WHERE Id = :accountId LIMIT 1];

        Map<String, String> htmlContentMap = new Map<String, String>();
        PageReference pdfPage = Page.Smart_Proposal_Pages; // Replace with actual VF Page Name
        //pdfPage.getParameters().put('id', accountId);
        pdfPage.getParameters().put('policyId', policyId);

        Blob pdfBlob = pdfPage.getContent();

        System.debug('this is the account id: ' + accountId);
        System.debug('this is the policy id: ' + policyId);
        System.debug('this is the pdf gen BLOB : ' + pdfBlob);

        return pdfBlob.toString();
        //String content = pdfBlob.toString();
        //System.debug('Blob as String: ' + content);

        //Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        //attachment.setFileName('Proposal_' + policyId + '.pdf');
        //attachment.setBody(pdfBlob);
        //attachment.setContentType('application/pdf');

        //Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        //email.setToAddresses(new String[] { acct.VRNA__Email__c });
        // email.setSubject('Your Insurance Proposal from Renegade');
        //email.setPlainTextBody('Please find attached your insurance proposal for your policy.');
        //email.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });

        //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email });
    }
}
