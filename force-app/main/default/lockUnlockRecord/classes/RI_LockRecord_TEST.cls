@isTest
public with sharing class RI_LockRecord_TEST {

    @isTest
    public static void lockRecord () {

        Account testAccount = RI_TestUtility.createAccount('testAccount');
        insert testAccount;
        
        RI_LockRecord.Request testReq = new RI_LockRecord.Request();
        testReq.recordId = testAccount.Id;
       
        List<RI_LockRecord.Request> reqList = new List<RI_LockRecord.Request>();
        reqList.add(testReq);

        List<RI_LockRecord.Response> lockResponseList = RI_LockRecord.lock(reqList);
         
        System.assertEquals(lockResponseList[0].isSuccess, true, 'Lock record should be succeed.');
        System.assertEquals(Approval.isLocked(testAccount.Id), true, 'Record should be unlocked.');

    }
}