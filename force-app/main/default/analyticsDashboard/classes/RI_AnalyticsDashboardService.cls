/**
 * Analytics Dashboard Service
 * Provides aggregated data for the LWC Analytics Dashboard
 * All methods apply base filter conditions and support dynamic date filtering
 */
public with sharing class RI_AnalyticsDashboardService {

    // Base filter conditions applied to all queries
    private static final String BASE_FILTER =
        'Active_Policy__c = TRUE AND ' +
        'CCV_Policy__c = FALSE AND ' +
        'VRNA__Branch__c != NULL AND ' +
        'VRNA__Account__r.RecordType.DeveloperName IN (\'Individual_Account_Customer\', \'Business_Account_Customer\')';

    /**
     * Get Total Customers by Branch
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch and customer count
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getTotalCustomersByBranch(Date startDate, Date endDate) {
        String query = 'SELECT VRNA__Branch__c branch, COUNT_DISTINCT(VRNA__Account__c) value ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c ORDER BY VRNA__Branch__c';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'Customers',
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get Total Policies In Force by Branch
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch and policy count
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getTotalPoliciesInForceByBranch(Date startDate, Date endDate) {
        String query = 'SELECT COUNT(Id) value, VRNA__Branch__c branch ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c ORDER BY VRNA__Branch__c';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'Policies In Force',
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get Total Premium by Branch
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch and total premium
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getTotalPremiumByBranch(Date startDate, Date endDate) {
        String query = 'SELECT SUM(VRNA__Initial_Premium_Amount__c) value, VRNA__Branch__c branch ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c ORDER BY VRNA__Branch__c';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'Total Premium',
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get Department-Wise Premium by Branch (for stacked bar chart)
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch, department, and premium
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getDepartmentWisePremiumByBranch(Date startDate, Date endDate) {
        String query = 'SELECT SUM(VRNA__Initial_Premium_Amount__c) value, VRNA__Branch__c branch, VRNA__Department__c department ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c, VRNA__Department__c ORDER BY VRNA__Branch__c ASC';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'Department Premium',
                (String) ar.get('department'),
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get Department Premium Percentage Split (for doughnut chart)
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with department and percentage
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getDepartmentPremiumPercentageSplit(Date startDate, Date endDate) {
        // First get total premium
        String totalQuery = 'SELECT SUM(VRNA__Initial_Premium_Amount__c) total ' +
                           'FROM VRNA__Policy__c ' +
                           'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            totalQuery += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        List<AggregateResult> totalResult = Database.query(totalQuery);
        Decimal totalPremium = totalResult.isEmpty() ? 0 : (Decimal) totalResult[0].get('total');

        if (totalPremium == 0) {
            return new List<RI_ChartDataDTO>();
        }

        // Then get department-wise premium
        String deptQuery = 'SELECT SUM(VRNA__Initial_Premium_Amount__c) value, VRNA__Department__c department ' +
                          'FROM VRNA__Policy__c ' +
                          'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            deptQuery += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        deptQuery += ' GROUP BY VRNA__Department__c ORDER BY VRNA__Department__c';

        List<AggregateResult> deptResults = Database.query(deptQuery);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : deptResults) {
            Decimal deptPremium = (Decimal) ar.get('value');
            Decimal percentage = (deptPremium / totalPremium) * 100;

            chartData.add(new RI_ChartDataDTO(
                null, // No branch for doughnut chart
                (String) ar.get('department'),
                deptPremium,
                percentage.setScale(2)
            ));
        }

        return chartData;
    }

    /**
     * Get New Policies by Branch
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch and new policy count
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getNewPoliciesByBranch(Date startDate, Date endDate) {
        String query = 'SELECT COUNT(Id) value, VRNA__Branch__c branch ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER + ' AND New_Business_Flag__c = TRUE';

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c ORDER BY VRNA__Branch__c';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'New Policies',
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get Cancelled Policies by Branch
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch and cancelled policy count
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getCancelledPoliciesByBranch(Date startDate, Date endDate) {
        String query = 'SELECT COUNT(Id) value, VRNA__Branch__c branch ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER + ' AND Cancelled_Flag__c = TRUE ' +
                      'AND (VRNA__Superseded_By__c = null OR (NOT VRNA__Superseded_By__r.RecordType.DeveloperName LIKE \'%Written%\'))';

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c ORDER BY VRNA__Branch__c';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'Cancelled Policies',
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get Policy Count per Department by Branch (for grouped bar chart)
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch, department, and policy count
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getPolicyCountPerDepartmentByBranch(Date startDate, Date endDate) {
        String query = 'SELECT COUNT(Id) value, VRNA__Branch__c branch, VRNA__Department__c department ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Effective_Date__c >= :startDate AND VRNA__Effective_Date__c <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c, VRNA__Department__c ORDER BY VRNA__Branch__c ASC';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'Policy Count',
                (String) ar.get('department'),
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }

    /**
     * Get New Customers by Branch (filtered by account creation date)
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List of ChartDataDTO with branch and new customer count
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ChartDataDTO> getNewCustomersByBranch(Date startDate, Date endDate) {
        String query = 'SELECT VRNA__Branch__c branch, COUNT_DISTINCT(VRNA__Account__c) value ' +
                      'FROM VRNA__Policy__c ' +
                      'WHERE ' + BASE_FILTER;

        if (startDate != null && endDate != null) {
            query += ' AND VRNA__Account__r.CreatedDate >= :startDate AND VRNA__Account__r.CreatedDate <= :endDate';
        }

        query += ' GROUP BY VRNA__Branch__c ORDER BY VRNA__Branch__c';

        List<AggregateResult> results = Database.query(query);
        List<RI_ChartDataDTO> chartData = new List<RI_ChartDataDTO>();

        for (AggregateResult ar : results) {
            chartData.add(new RI_ChartDataDTO(
                (String) ar.get('branch'),
                'New Customers',
                (Decimal) ar.get('value')
            ));
        }

        return chartData;
    }
}
