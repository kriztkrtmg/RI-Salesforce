({
    handleSubmit: function (component, event, helper) {
    },

    handleSuccess: function (component, event, helper) {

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
        var errors = event.getParams().error;
        console.error(errors);
    }
})