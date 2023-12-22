trigger RI_Account_RecordType_Initial_Trigger on Account (before insert) {
    
    new RI_AccountRecordTypeInitial(Trigger.new).createAccountRecordTypeInitial(Trigger.new);
}