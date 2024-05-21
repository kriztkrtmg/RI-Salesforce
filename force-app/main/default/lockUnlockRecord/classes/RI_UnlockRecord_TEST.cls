@isTest
public with sharing class RI_UnlockRecord_TEST {

    @isTest
    public static void canUnlockRecord () {

        Account testAccount = RI_TestUtility.createAccount('testAccount');
        insert testAccount;
        
        Approval.lock(testAccount.Id);

        RI_UnlockRecord.Request testReq = new RI_UnlockRecord.Request();
        testReq.recordId = testAccount.Id;
       
        List<RI_UnlockRecord.Request> reqList = new List<RI_UnlockRecord.Request>();
        reqList.add(testReq);

        List<RI_UnlockRecord.Response> unlockResponseList = RI_UnlockRecord.unlock(reqList);
         
        System.assertEquals(unlockResponseList[0].isSuccess, true, 'Unlock record should be succeed.');
        System.assertEquals(Approval.isLocked(testAccount.Id), false, 'Record should be unlocked.');

    }
}