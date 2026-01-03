/**
 * @description Service class responsible for building SOQL queries for policy remarketing
 */
public class RI_RenewPolicyQueryBuilder {
    private static final List<String> EXCLUDED_STATUSES = new List<String>{
        'Not Written (Not Sold)',
        'Non-Renewed',
        'Cancelled',
        'Flat Cancelled'
    };

    /**
     * @description Builds the SOQL query for eligible policies
     * @return String containing the complete SOQL query
     * @throws AuraHandledException if user doesn't have access to the Policy object
     */
    public String buildEligiblePoliciesQuery() {
        try {
            Logger.info('RI_RenewPolicyQueryBuilder.buildEligiblePoliciesQuery() - Starting query build');
            validatePolicyAccess();
            Logger.info('RI_RenewPolicyQueryBuilder.buildEligiblePoliciesQuery() - Policy access validated');

            String fieldsList = getFieldsList();
            String whereClause = buildWhereClause();
            String query = 'SELECT ' + fieldsList + ' FROM VRNA__Policy__c WHERE ' + whereClause;

            Logger.info(
                'RI_RenewPolicyQueryBuilder.buildEligiblePoliciesQuery() - Query built successfully. Fields count: ' +
                fieldsList.split(',').size()
            );
            return query;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyQueryBuilder.buildEligiblePoliciesQuery() - Failed to build query. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Builds query for LOB policies by parent IDs
     * @param policyIds List of parent policy IDs
     * @return String containing the LOB policies query
     */
    public String buildLOBPoliciesQuery(List<Id> policyIds) {
        try {
            Logger.info(
                'RI_RenewPolicyQueryBuilder.buildLOBPoliciesQuery() - Building LOB query for ' +
                    (policyIds != null ? policyIds.size() : 0) +
                    ' parent policy IDs'
            );
            validatePolicyAccess();

            String query =
                'SELECT ' +
                getFieldsList() +
                ' FROM VRNA__Policy__c ' +
                ' WHERE VRNA__LOBs_Parent_Policy__c IN :policyIds';

            Logger.info('RI_RenewPolicyQueryBuilder.buildLOBPoliciesQuery() - LOB query built successfully');
            return query;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyQueryBuilder.buildLOBPoliciesQuery() - Failed to build LOB query. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Validates user access to Policy object
     * @throws AuraHandledException if user doesn't have access
     */
    private void validatePolicyAccess() {
        if (!Schema.SObjectType.VRNA__Policy__c.isAccessible()) {
            String errorMsg = 'Insufficient access to Policy object';
            Logger.error('RI_RenewPolicyQueryBuilder.validatePolicyAccess() - ' + errorMsg);
            throw new AuraHandledException(errorMsg);
        }
    }

    /**
     * @description Builds the WHERE clause for the main query
     * @return String containing the WHERE clause
     */
    private String buildWhereClause() {
        List<String> conditions = new List<String>{
            'VRNA__LOBs_Parent_Policy__c = NULL',
            'VRNA__Superseded_By__c = NULL',
            'VRNA__Record_Type_Code__c = \'W\'',
            buildExcludedStatusCondition(),
            buildDepartmentCondition(),
            'VRNA__Expiration_Date__c > TODAY',
            'CCV_Policy__c = false'
        };

        return String.join(conditions, ' AND ');
    }

    /**
     * @description Builds the excluded status condition for the SOQL query
     * @return String containing the excluded status condition
     */
    private String buildExcludedStatusCondition() {
        List<String> quotedStatuses = new List<String>();
        for (String status : EXCLUDED_STATUSES) {
            quotedStatuses.add('\'' + status + '\'');
        }
        return 'VRNA__Status__c NOT IN (' + String.join(quotedStatuses, ', ') + ')';
    }

    /**
     * @description Builds the department-specific conditions
     * @return String containing department conditions
     */
    private String buildDepartmentCondition() {
        return '(' +
            '(VRNA__Department__c IN (\'Personal\', \'Benefits\') AND VRNA__Days_Until_Expired__c <= 90) ' +
            'OR (VRNA__Department__c IN (\'Commercial\', \'Trucking\') AND VRNA__Days_Until_Expired__c <= 120)' +
            ')';
    }

    /**
     * @description Returns a comma-separated string of all fields needed for policy queries
     * @return String containing all required field names
     * @throws AuraHandledException if user doesn't have access to required fields
     */
    private String getFieldsList() {
        try {
            List<String> fields = getRequiredFields();
            Logger.info('RI_RenewPolicyQueryBuilder.getFieldsList() - Total required fields: ' + fields.size());

            List<String> accessibleFields = filterAccessibleFields(fields);
            Logger.info('RI_RenewPolicyQueryBuilder.getFieldsList() - Accessible fields: ' + accessibleFields.size());

            if (accessibleFields.isEmpty()) {
                String errorMsg =
                    'Insufficient access to required Policy fields. Required: ' +
                    fields.size() +
                    ', Accessible: 0';
                Logger.error('RI_RenewPolicyQueryBuilder.getFieldsList() - ' + errorMsg);
                throw new AuraHandledException(errorMsg);
            }

            return String.join(accessibleFields, ', ');
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyQueryBuilder.getFieldsList() - Unexpected error. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Returns list of all required fields
     * @return List<String> containing field names
     */
    private List<String> getRequiredFields() {
        return new List<String>{
            'AOR_Date__c',
            'Customer_Service_Representative__c',
            'Billed_Via_Broker__c',
            'Bookroll_Policy__c',
            'Cloned_for_remarketing__c',
            'Name',
            'OwnerId',
            'Pay_Mode__c',
            'Payment_Type__c',
            'Policy_Term__c',
            'Primary_Contact__c',
            'Prior_Agency__c',
            'RecordTypeId',
            'Risk_Address__c',
            'VRNA__Account__c',
            'VRNA__Account_Manager__c',
            'VRNA__Address_1__c',
            'VRNA__Address_2__c',
            'VRNA__Agency__c',
            'VRNA__Agency_Business_Type__c',
            'VRNA__Agency_Code__c',
            'VRNA__Agency_Percent__c',
            'VRNA__Annualized_Commission__c',
            'VRNA__Annualized_Premium__c',
            'VRNA__Billing_Company__c',
            'VRNA__Billing_Frequency__c',
            'VRNA__Billing_Type__c',
            'VRNA__Branch__c',
            'VRNA__Broker__c',
            'VRNA__Broker_Commission_Basis__c',
            'VRNA__Broker_Commission_Percent__c',
            'VRNA__Business_Phone__c',
            'VRNA__Carrier_Business_Type__c',
            'VRNA__City__c',
            'VRNA__Commission_Basis__c',
            'VRNA__Country_Insured__c',
            'VRNA__Date_First_Written__c',
            'VRNA__Date_Sold__c',
            'VRNA__Default_Agency_Commission__c',
            'VRNA__Department__c',
            'VRNA__Effective_Date__c',
            'VRNA__Expiration_Date__c',
            'VRNA__FEIN_or_SSN__c',
            'VRNA__First_Named_Insured__c',
            'VRNA__Homeowner_Policy_Type__c',
            'VRNA__House__c',
            'VRNA__Individual__c',
            'VRNA__Is_Managed_Policy__c',
            'VRNA__Issuing_Carrier__c',
            'VRNA__LOBs_Parent_Policy__c',
            'VRNA__Non_Admitted__c',
            'VRNA__Package_Type__c',
            'VRNA__Policy_Description__c',
            'VRNA__Policy_Issuing_State_picklist__c',
            'VRNA__Policy_Number__c',
            'VRNA__Policy_Type__c',
            'VRNA__Postal_Code__c',
            'VRNA__Primary_Producer__c',
            'VRNA__Prior_Expired_Policy__c',
            'VRNA__Prior_Policy_Expiration_Date__c',
            'VRNA__Prior_Policy_Status__c',
            'VRNA__State_txt__c',
            'VRNA__Status__c',
            'VRNA__Sub_Producer__c',
            'VRNA__Sub_Producer_2__c',
            'VRNA__Superseded_By__c',
            'Parent_Child_Relation_Id__c',
            'VRNA__Days_Until_Expired__c'
        };
    }

    /**
     * @description Filters fields based on accessibility
     * @param fields List of field names to filter
     * @return List<String> containing accessible fields only
     */
    private List<String> filterAccessibleFields(List<String> fields) {
        List<String> accessibleFields = new List<String>();
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.VRNA__Policy__c.fields.getMap();

        for (String field : fields) {
            if (fieldMap.containsKey(field) && fieldMap.get(field).getDescribe().isAccessible()) {
                accessibleFields.add(field);
            }
        }

        return accessibleFields;
    }
}
