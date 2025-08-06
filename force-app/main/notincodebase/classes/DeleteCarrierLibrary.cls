public class DeleteCarrierLibrary {
	public static void deleteCarrierLibrary(){
        List <Carrier_Library__c> carrierList = [select Id  from Carrier_Library__c];
        Delete carrierList;
    }
}

//DeleteCarrierLibrary.deleteCarrierLibrary();