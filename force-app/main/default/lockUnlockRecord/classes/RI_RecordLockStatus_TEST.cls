@isTest
public with sharing class RI_RecordLockStatus_TEST {
   
    @isTest
    public static void canGetRecordLockStatus () {

        Account testAccount = RI_TestUtility.createAccount('testAccount');
        insert testAccount;

        Approval.lock(testAccount.Id);

        RI_RecordLockStatus.Request testReq = new RI_RecordLockStatus.Request();
        testReq.recordId = testAccount.Id;
       
        List<RI_RecordLockStatus.Request> reqList = new List<RI_RecordLockStatus.Request>();
        reqList.add(testReq);

        List<RI_RecordLockStatus.Response> getstatusResponseList = RI_RecordLockStatus.getStatus(reqList);
         
        System.assertEquals(getstatusResponseList[0].locked, true, 'Record should be unlocked.');
       
    }

}