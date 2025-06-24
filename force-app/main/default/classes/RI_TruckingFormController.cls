/**
 * @description
 * Controller for generating and managing trucking intake forms related to an Account record.
 * This controller fetches Account, Driver, and Vehicle-related data to render trucking submissions,
 * and integrates with DocuSeal to generate PDFs from HTML content.
 *
 * @author Kishan
 */
@SuppressWarnings('PMD.ApexXSSFromURLParam')
public with sharing class RI_TruckingFormController {
    /** The Account record for the trucking form */
    public Account account { get; private set; }

    /** List of vehicles related to the Account */
    public List<Vehicle__c> vehicles { get; private set; }

    /** List of drivers associated with the Account */
    public List<Driver__c> drivers { get; private set; }

    /** Parsed list of commodities hauled by the Account */
    public List<String> commoditiesList { get; private set; }

    /** User-facing label for the Radius of Operation picklist field */
    public String radiusOfOperationLabel { get; private set; }

    /**
     * Default constructor for Visualforce usage.
     * Initializes data based on 'accountId' query parameter.
     */
    public RI_TruckingFormController() {
        String accountId = ApexPages.currentPage().getParameters().get('accountId');
        if (accountId != null) {
            initializeData(accountId);
        }
    }

    /**
     * Constructor for StandardController usage in Visualforce.
     *
     * @param stdController StandardController instance to extract the Account Id.
     */
    public RI_TruckingFormController(ApexPages.StandardController stdController) {
        String accountId = stdController.getId();
        if (accountId != null) {
            initializeData(accountId);
        }
    }

    /**
     * Initializes account, vehicle, trailer, driver, and commodity data.
     *
     * @param accountId The Id of the Account to fetch data for.
     */
    private void initializeData(String accountId) {
        try {
            // Account data
            account = [
                SELECT
                    Id,
                    Name,
                    VRNA__Date_Business_Started__c,
                    VRNA__D_B_A__c,
                    DOT_Number__c,
                    MC_Number__c,
                    VRNA__Federal_TaxID__c,
                    ShippingStreet,
                    ShippingCity,
                    ShippingState,
                    ShippingPostalCode,
                    ShippingCountry,
                    BillingStreet,
                    BillingCity,
                    BillingState,
                    BillingPostalCode,
                    BillingCountry,
                    Phone,
                    VRNA__Email__c,
                    Radius_of_Operation__c,
                    Motor_Truck_Cargo_Limit__c,
                    Trailer_Interchange_Limit__c,
                    Non_Owned_Trailer_Limit__c,
                    GeneralLiability__c,
                    Commodities_Hauled__c,
                    Combined_Single_Limit__c
                FROM Account
                WHERE Id = :accountId
            ];

            // Radius picklist label
            radiusOfOperationLabel = getPicklistLabel(
                'Account',
                'Radius_of_Operation__c',
                account.Radius_of_Operation__c
            );

            // Commodities parsing
            commoditiesList = new List<String>();
            if (String.isNotBlank(account.Commodities_Hauled__c)) {
                for (String c : account.Commodities_Hauled__c.split(',')) {
                    String cleaned = c.trim();
                    if (!String.isEmpty(cleaned)) {
                        commoditiesList.add(cleaned);
                    }
                }
            }

            // Vehicles (Tractors or Box Trucks)
            vehicles = [
                SELECT Id, Year__c, Make__c, Model__c, VIN__c, Value__c, Body_Type__c
                FROM Vehicle__c
                WHERE Account__c = :accountId
                ORDER BY CreatedDate
            ];

            // Drivers
            drivers = [
                SELECT
                    Id,
                    First_Name__c,
                    Last_Name__c,
                    Date_of_Birth__c,
                    Date_of_Hire__c,
                    Driver_License__c,
                    State__c,
                    Years_Experience__c
                FROM Driver__c
                WHERE Account__c = :accountId
                ORDER BY CreatedDate
            ];
        } catch (Exception e) {
            ApexPages.addMessage(
                new ApexPages.Message(ApexPages.Severity.ERROR, 'Error loading data: ' + e.getMessage())
            );
        }
    }

    /**
     * Retrieves the label of a picklist value based on its API name.
     *
     * @param sObjectName The name of the sObject.
     * @param fieldName The API name of the field.
     * @param apiValue The stored picklist value to convert to label.
     * @return The label corresponding to the API value, or the API value if no label is found.
     */
    private String getPicklistLabel(String sObjectName, String fieldName, String apiValue) {
        if (String.isBlank(apiValue)) {
            return '';
        }
        Schema.SObjectType sType = Schema.getGlobalDescribe().get(sObjectName);
        if (sType == null) {
            return apiValue;
        }

        Schema.DescribeSObjectResult describeResult = sType.getDescribe();
        Schema.DescribeFieldResult fieldDescribe = describeResult.fields.getMap().get(fieldName).getDescribe();

        for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
            if (entry.getValue() == apiValue) {
                return entry.getLabel();
            }
        }
        return apiValue;
    }

    /**
     * @description
     * Generates the trucking intake form HTML content by rendering the associated Visualforce page.
     *
     * @param accountId The Id of the Account record to generate the form for.
     * @return The rendered HTML string.
     * @throws AuraHandledException If accountId is missing or rendering fails.
     */
    @AuraEnabled(cacheable=false)
    public static String generateTruckingFormHtml(String accountId) {
        if (String.isBlank(accountId)) {
            throw new AuraHandledException('Account ID is required');
        }

        PageReference pdfPage = Page.Trucking_Intake_PDF;
        pdfPage.getParameters().put('accountId', accountId);

        try {
            if (Test.isRunningTest()) {
                return '<html><body>Test HTML</body></html>';
            } else {
                return pdfPage.getContent().toString();
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error generating PDF: ' + e.getMessage());
        }
    }

    /**
     * @description
     * Sends the generated trucking form HTML to DocuSeal for PDF generation and returns the result.
     *
     * @param accountId The Id of the Account to generate and send the form for.
     * @return JSON response from DocuSeal including the document URL.
     * @throws AuraHandledException If HTML generation or sending to DocuSeal fails.
     */
    @AuraEnabled
    public static String sendToDocuSeal(String accountId) {
        if (String.isBlank(accountId)) {
            throw new AuraHandledException('Account ID is required');
        }

        try {
            String htmlContent = generateTruckingFormHtml(accountId);
            String templateName = 'Trucking Submission Form - ' + accountId;
            String folderName = 'TruckingForms';

            Map<String, Object> additionalConfig = new Map<String, Object>{
                'description' => 'Generated Trucking Form for Account ' + accountId
            };

            if (Test.isRunningTest()) {
                return '{"documents":[{"url":"https://docuseal.com/file/sample.pdf"}]}';
            } else {
                return RI_DocuSealTemplateController.createTemplate(
                    templateName,
                    htmlContent,
                    folderName,
                    additionalConfig
                );
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error sending to DocuSeal: ' + e.getMessage());
        }
    }
}
