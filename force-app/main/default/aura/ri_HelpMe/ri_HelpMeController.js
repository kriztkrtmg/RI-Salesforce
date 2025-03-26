(
    {   
    init: function (component, event, helper) {
        var initialFormValues = {
            Area__c: '',
            Priority__c: '',
            Subject__c: '',
            Ticket_Details__c: ''
        };
        component.set("v.initialFormValues", initialFormValues);
    },
    handleSubmit: function (component, event, helper) {
        event.preventDefault(); // Prevent the default submit
        component.set("v.isSubmitting", true); // Set flag to true before submission
        var fields = event.getParam("fields");
        fields.Requestor__c = $A.get("$SObjectType.CurrentUser.Id"); 
        component.find("recordEditForm").submit(fields);
    },

    handleSuccess: function (component, event, helper) {
        component.set("v.isSubmitting", false); // Reset flag on success

        //Clearing the form after submition
        component.set("v.recordId", null);
        var inputFields = component.find("recordEditForm").get("v.body");
        inputFields.forEach(function (inputField) {
            if (inputField.isInstanceOf("lightning:inputField")) {
                inputField.reset();
            }
        });

        var recordId = event.getParams().response.id;
        var recordName = event.getParams().response.fields.Name.value;
        var toastMessage = "Your request has been saved successfully with the ticket ";

        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Success!",
            "variant": "success",
            'duration': '8000',
            "message": toastMessage,
            "type": "success",
            "messageTemplate": "{0} {1}",
            "messageTemplateData": [
                toastMessage,
                {
                    "url": "",
                    "label": recordName,
                    "executionComponent" : {
                        "descriptor": "markup://force:navigateToSObject",
                        "attributes": { recordId: recordId, slideDevName: "detail" },
                        "isEvent": true,
                        "isClientSideCreatable": true,
                        "componentName": 'navigateToSObject'

                    }
                }
            ]
        });
        toastEvent.fire();

        var utilityAPI = component.find("ub");
        utilityAPI.minimizeUtility();
    },

    handleError: function (component, event, helper) {
        component.set("v.isSubmitting", false); // Reset flag on error
        
        var errors = event.getParams().error;
        console.error(errors);
        var toastEvent = $A.get("e.force:showToast");
        var toastMessage = "Your request has failed to submit due to technical errors. Please try again later.";
        toastEvent.setParams({
            "title": "Failure!",
            "variant": "error",
            'duration': '5000',
            "message": toastMessage,
            "type": "error"
        });
    }
})