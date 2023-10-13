@SuppressWarnings( 'PMD.ApexSOQLInjection' )
public without sharing class RI_QuestionDisplayScreenSelector {
    @TestVisible
    static List<Question_Display_Screen__mdt> mockedData;
    static List<String> fields = new List<String>{
        'MasterLabel',
        'API_Name__c',
        'Lob__c',
        'Priority__c',
        'Quick_Quote__c'
    };

    public static List<Question_Display_Screen__mdt> getAllQuestionScreens(Quote_Request__c quoteRequest){
        Boolean quickQuote = quoteRequest.Quick_Quote__c;
        String qry = 'SELECT ' + String.join(fields, ',');
        qry += ' FROM Question_Display_Screen__mdt';
        if(quickQuote == true){
            qry+=' WHERE Quick_Quote__c = true';
        }
        return doQuery(qry);
    }

    static List<Question_Display_Screen__mdt> doQuery(String qry){
        if(Test.isRunningTest()){
            return mockedData;
        }
        return Database.query(qry);
    }
}
