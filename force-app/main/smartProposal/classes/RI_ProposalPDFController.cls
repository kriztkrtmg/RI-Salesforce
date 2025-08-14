// Apex Controller for Proposal PDF Rendering and Emailing
/**
 * @description
 * Controller class to generate PDF proposals for insurance policies.
 * Fetches Account and Policy data and formats it for Visualforce rendering.
 */
public with sharing class RI_ProposalPDFController {
    /**
     * @description
     * Account record displayed on the Visualforce proposal PDF page.
     * Typically represents the client or policyholder.
     */
    public Account acct { get; set; }
    /**
     * @description
     * Policy record rendered on the Visualforce proposal PDF page.
     */
    public VRNA__Policy__c policy { get; set; }
    /**
     * @description
     * Account record of the logged-in user or proposal creator, used for display or tracking.
     */
    public Account user { get; set; }
    /**
     * @description
     * Contact record associated with the Account, shown on the proposal page.
     */
    public Contact contact { get; set; }
    /**
     * @description
     * comparison record associated with the VRNA_Policy__c, shown on the proposal page.
     */
    public String comparisonHtml { get; set; }

    /**
     * @description
     * Updates the Smart Proposal comparison HTML content for a given policy.
     * This method is exposed to Lightning components and performs a CRUD check before updating.
     *
     * @param policyId The ID of the VRNA__Policy__c record to update.
     * @param htmlContent The HTML string to store in the Smart_Proposal_Comparison__c field.
     * @throws AuraHandledException if the user does not have update access to the policy record.
     */
    @AuraEnabled
    public static void updateComparisonHtml(String policyId, String htmlContent) {
        // Check if user has update access on VRNA__Policy__c

        if (Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, Smart_Proposal_Comparison__c = htmlContent);
            update policy;
        } else {
            // Optionally, throw an exception or handle insufficient access
            throw new AuraHandledException('You do not have permission to update this policy.');
        }
    }

    /**
     * @description
     * Constructor for the RI_ProposalPDFController class. This initializes the controller
     * for use in a Visualforce page that renders a proposal PDF.
     *
     * It extracts the `id` (Account ID) and `policyId` (Policy ID) from the current page URL parameters,
     * safely decodes and escapes them to prevent XSS, and calls `loadProposalData()` to load
     * the related policy and account data if a policy ID is present.
     */
    public RI_ProposalPDFController() {
        String accountId = EncodingUtil.urlDecode(
            ApexPages.currentPage().getParameters().get('id').escapeHtml4(),
            'UTF-8'
        );
        String policyId = EncodingUtil.urlDecode(
            ApexPages.currentPage().getParameters().get('policyId').escapeHtml4(),
            'UTF-8'
        );

        if (policyId != null) {
            loadProposalData(accountId, policyId);
        }
    }

    //@description
    //method to fetch user from policy
    private Account fetchUserFromPolicy(VRNA__Policy__c policy) {
        if (policy == null) {
            return null;
        }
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

    /**
     * @description
     * Loads proposal-related data for the given account and policy IDs.
     * Retrieves the VRNA__Policy__c record, the associated Account, the primary Contact,
     * and the user related to the policy. Sets values for use in Visualforce rendering.
     *
     * Performs object- and field-level security checks before querying Account and Contact records.
     *
     * @param accountId The ID of the Account related to the proposal. This may be reassigned based on the policy’s VRNA__Account__c field.
     * @param policyId The ID of the VRNA__Policy__c record to fetch data from.
     */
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

        if (
            Schema.sObjectType.Account.isAccessible() && Schema.sObjectType.Account.fields.VRNA__Email__c.isAccessible()
        ) {
            acct = [
                SELECT Id, Name, VRNA__Email__c
                FROM Account
                WHERE Id = :accountId
                LIMIT 1
            ];
        }

        if (
            Schema.sObjectType.Contact.isAccessible() &&
            Schema.sObjectType.Contact.fields.Email.isAccessible() &&
            Schema.sObjectType.Contact.fields.Phone.isAccessible()
        ) {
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
        }
        comparisonHtml = policy.Comparison_Summary__c;

        user = fetchUserFromPolicy(policy);
    }

    // Send email with attached PDF per policy
    /**
     * @description
     * Generates a proposal PDF for the specified policy using a Visualforce page and returns its content as a string.
     * Intended for sending insurance proposal emails, though the actual email-sending logic is currently commented out.
     *
     * The method builds the Visualforce page with the policy ID as a URL parameter, renders it to a PDF,
     * and returns the PDF content as a base64-encoded string.
     *
     * @param accountId The ID of the Account associated with the proposal (currently unused in the method).
     * @param policyId The ID of the Policy used to populate the Visualforce proposal.
     * @return A string representation of the rendered PDF proposal (base64-encoded).
     *
     * @throws AuraHandledException if Visualforce rendering fails.
     */
    @AuraEnabled
    public static String sendProposalEmail(Id accountId, Id policyId) {
        System.debug('the account id'+accountId);
        System.debug('the policy id'+policyId);
        try {
            // Null checks
        if (accountId == null || policyId == null) {
            throw new AuraHandledException('Account Id or Policy Id is null.');
        }
        //Account acct = [SELECT Name, VRNA__Email__c FROM Account WHERE Id = :accountId LIMIT 1];

        //Map<String, String> htmlContentMap = new Map<String, String>();
        PageReference pdfPage = Page.Smart_Proposal_Pages; // Replace with actual VF Page Name
        pdfPage.getParameters().put('id', accountId);
        pdfPage.getParameters().put('policyId', policyId);

        Blob pdfBlob = pdfPage.getContent();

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
    }catch (Exception e) {
        System.debug('Exception in sendProposalEmail: ' + e.getMessage());
        throw new AuraHandledException('Proposal generation failed: ' + e.getMessage());
    }
}

    // /**
    // * @description Sends an insurance proposal email with a PDF attachment to the primary email address on the specified Account.
    // *
    // * This method performs the following steps:
    // * - Retrieves the Account record to obtain the email address from the VRNA__Email__c field.
    // * - Renders a Visualforce page (Smart_Proposal_Pages) to generate the proposal as a PDF.
    // * - Attaches the generated PDF to an email.
    // * - Sends the email to the Account's email address.
    // *
    // * @param accountId The ID of the Account receiving the proposal.
    // * @param policyId The ID of the associated policy used for the proposal PDF.
    // * @return A confirmation message indicating successful email delivery.
    // * @throws AuraHandledException if the Account email is missing or PDF generation fails.
    // */
    // @AuraEnabled
    // public static String sendProposalEmailToAccount(Id accountId, Id policyId) {
    //     // Step 1: Get recipient email from account
    //     Account acct = [
    //         SELECT Name, VRNA__Email__c
    //         FROM Account
    //         WHERE Id = :accountId
    //         LIMIT 1
    //     ];

    //     if (String.isBlank(acct.VRNA__Email__c)) {
    //         throw new AuraHandledException('Missing VRNA__Email__c on Account.');
    //     }

    //     // Step 2: Generate the proposal PDF
    //     PageReference pdfPage = Page.Smart_Proposal_Pages;
    //     pdfPage.getParameters().put('id', accountId);
    //     pdfPage.getParameters().put('policyId', policyId);

    //     Blob pdfBlob = pdfPage.getContentAsPDF();

    //     // Step 3: Build the PDF attachment
    //     Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
    //     attachment.setFileName('Proposal_' + policyId + '.pdf');
    //     attachment.setBody(pdfBlob);
    //     attachment.setContentType('application/pdf');

    //     // Step 4: Create the email message
    //     Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
    //     email.setToAddresses(new List<String>{ acct.VRNA__Email__c });
    //     email.setSubject('Your Insurance Proposal from Renegade');
    //     email.setPlainTextBody(
    //         'Hello ' + acct.Name + ',\n\nAttached is your proposal document.\n\nBest regards,\nRenegade Insurance'
    //     );
    //     email.setFileAttachments(new List<Messaging.EmailFileAttachment>{ attachment });

    //     // Step 5: Send the email
    //     Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });

    //     return 'Email sent successfully to ' + acct.VRNA__Email__c;
    // }
}